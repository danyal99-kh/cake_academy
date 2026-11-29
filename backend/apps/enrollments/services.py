import secrets
import string
from datetime import timedelta

from django.db import transaction, IntegrityError
from django.utils import timezone

from apps.audit.utils import log_action

from .models import Enrollment, EnrollmentEvent


AMBIGUOUS = "0O1Il"


def gen_tracking_code():
    alphabet = "".join(c for c in string.ascii_uppercase + string.digits if c not in AMBIGUOUS)
    while True:
        code = "CK-" + "".join(secrets.choice(alphabet) for _ in range(6))
        if not Enrollment.objects.filter(tracking_code=code).exists():
            return code


def expire_stale_enrollments():
    now = timezone.now()
    qs = Enrollment.objects.filter(
        status__in=["pending_payment", "pending_review"],
    )
    for e in qs:
        if e.status == "pending_payment" and e.reservation_expires_at and e.reservation_expires_at <= now:
            _expire_one(e)
        elif e.status == "pending_review" and e.review_expires_at and e.review_expires_at <= now:
            _expire_one(e)


def _expire_one(enrollment):
    with transaction.atomic():
        e = Enrollment.objects.select_for_update().get(pk=enrollment.pk)
        if e.status not in ("pending_payment", "pending_review"):
            return e
        e.status = "expired"
        e.save(update_fields=["status", "updated_at"])
        EnrollmentEvent.objects.create(
            enrollment=e,
            status="expired",
            message="رزرو به دلیل اتمام مهلت منقضی شد.",
            actor=None,
        )
    return e


def create_enrollment(student, course_slug, session_id):
    from apps.courses.models import Course
    from apps.sessions.models import CourseSession

    expire_stale_enrollments()

    try:
        course = Course.objects.get(slug=course_slug)
    except Course.DoesNotExist:
        raise ValueError(("not_found", "دوره یافت نشد."))

    if not course.is_published or course.is_archived:
        raise ValueError(("not_found", "دوره در دسترس نیست."))

    try:
        session = CourseSession.objects.get(pk=session_id, course=course)
    except CourseSession.DoesNotExist:
        raise ValueError(("not_found", "گروه یافت نشد."))

    now = timezone.now()
    if not session.registration_open:
        raise ValueError(("validation", "ثبت‌نام برای این گروه بسته است."))
    if now < session.registration_opens_at or now >= session.registration_closes_at:
        raise ValueError(("registration_closed", "پنجره ثبت‌نام بسته است."))

    # duplicate check
    existing = Enrollment.objects.filter(student=student, session=session, status__in=Enrollment.ACTIVE_STATUSES).first()
    if existing:
        raise ValueError(("duplicate_enrollment", "ثبت‌نام فعال قبلی وجود دارد.", existing.id))

    with transaction.atomic():
        session = CourseSession.objects.select_for_update().get(pk=session.pk)
        # re-check window maybe
        expire_stale_enrollments()
        reserved = Enrollment.objects.filter(session=session, status__in=Enrollment.ACTIVE_STATUSES).count()
        if reserved >= session.capacity:
            raise ValueError(("capacity_full", "ظرفیت این گروه تکمیل شده است."))
        # duplicate re-check under lock
        existing = Enrollment.objects.filter(student=student, session=session, status__in=Enrollment.ACTIVE_STATUSES).first()
        if existing:
            raise ValueError(("duplicate_enrollment", "ثبت‌نام فعال قبلی وجود دارد.", existing.id))

        enrollment = Enrollment.objects.create(
            student=student,
            course=course,
            session=session,
            tracking_code=gen_tracking_code(),
            status=Enrollment.Status.PENDING_PAYMENT,
            price_snapshot=course.price,
            course_title_snapshot=course.title,
            course_slug_snapshot=course.slug,
            course_type_snapshot=course.type,
            session_title_snapshot=session.title,
            session_start_snapshot=session.start_date,
            session_location_snapshot=session.location,
            reservation_expires_at=now + timedelta(hours=6),
        )
        EnrollmentEvent.objects.create(
            enrollment=enrollment,
            status="pending_payment",
            message="ثبت‌نام ایجاد شد و در انتظار پرداخت است.",
            actor=student,
        )
    return enrollment


def report_payment(enrollment, student):
    expire_stale_enrollments()
    if enrollment.student_id != student.id:
        raise ValueError(("forbidden", "دسترسی مجاز نیست."))
    # reload
    enrollment = Enrollment.objects.get(pk=enrollment.pk)
    if enrollment.status == "pending_review":
        return enrollment  # idempotent
    if enrollment.status != "pending_payment":
        raise ValueError(("conflict", "وضعیت ثبت‌نام اجازه گزارش پرداخت را نمی‌دهد."))
    if enrollment.reservation_expires_at <= timezone.now():
        # expired
        _expire_one(enrollment)
        raise ValueError(("conflict", "رزرو منقضی شده است."))
    enrollment.status = "pending_review"
    enrollment.review_expires_at = timezone.now() + timedelta(hours=24)
    enrollment.save(update_fields=["status", "review_expires_at", "updated_at"])
    EnrollmentEvent.objects.create(
        enrollment=enrollment,
        status="pending_review",
        message="فیش پرداخت گزارش شد و در انتظار بررسی است.",
        actor=student,
    )
    return enrollment


def approve_enrollment(enrollment, admin):
    expire_stale_enrollments()
    enrollment = Enrollment.objects.get(pk=enrollment.pk)
    if enrollment.status != "pending_review":
        raise ValueError(("conflict", "فقط ثبت‌نام‌های در انتظار بررسی قابل تأیید هستند."))
    if enrollment.review_expires_at and enrollment.review_expires_at <= timezone.now():
        _expire_one(enrollment)
        raise ValueError(("conflict", "مهلت بررسی به پایان رسیده است."))
    enrollment.status = "confirmed"
    enrollment.save(update_fields=["status", "updated_at"])
    EnrollmentEvent.objects.create(
        enrollment=enrollment,
        status="confirmed",
        message="پرداخت تأیید شد و ثبت‌نام قطعی گردید.",
        actor=admin,
    )
    log_action(admin, "enrollment_approved", "enrollment", enrollment.id, f"Approved {enrollment.tracking_code}")
    return enrollment


def reject_enrollment(enrollment, admin):
    expire_stale_enrollments()
    enrollment = Enrollment.objects.get(pk=enrollment.pk)
    if enrollment.status not in ("pending_payment", "pending_review"):
        raise ValueError(("conflict", "وضعیت ثبت‌نام اجازه رد را نمی‌دهد."))
    enrollment.status = "rejected"
    enrollment.save(update_fields=["status", "updated_at"])
    EnrollmentEvent.objects.create(
        enrollment=enrollment,
        status="rejected",
        message="پرداخت رد شد.",
        actor=admin,
    )
    log_action(admin, "enrollment_rejected", "enrollment", enrollment.id, f"Rejected {enrollment.tracking_code}")
    return enrollment
