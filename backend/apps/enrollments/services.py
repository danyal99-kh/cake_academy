import secrets
import string

from django.db import transaction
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


def create_enrollment(student, course_slug, session_id):
    from apps.courses.models import Course
    from apps.sessions.models import CourseSession

    try:
        course = Course.objects.get(slug=course_slug)
    except Course.DoesNotExist:
        raise ValueError(("not_found", "دوره مورد نظر پیدا نشد."))

    if not course.is_published or course.is_archived:
        raise ValueError(("not_found", "دوره در حال حاضر در دسترس نیست."))

    try:
        session = CourseSession.objects.get(pk=session_id, course=course)
    except CourseSession.DoesNotExist:
        raise ValueError(("not_found", "گروه مورد نظر پیدا نشد."))

    now = timezone.now()
    if not session.registration_open:
        raise ValueError(("validation", "ثبت‌نام برای این گروه بسته است."))
    if now < session.registration_opens_at or now >= session.registration_closes_at:
        raise ValueError(("registration_closed", "زمان ثبت‌نام برای این گروه به پایان رسیده است."))

    # duplicate check
    existing = Enrollment.objects.filter(student=student, session=session, status__in=Enrollment.ACTIVE_STATUSES).first()
    if existing:
        raise ValueError(("duplicate_enrollment", "شما قبلاً برای این گروه ثبت‌نام کرده‌اید.", existing.id))

    with transaction.atomic():
        session = CourseSession.objects.select_for_update().get(pk=session.pk)
        # re-check window maybe
        reserved = Enrollment.objects.filter(session=session, status__in=Enrollment.ACTIVE_STATUSES).count()
        if reserved >= session.capacity:
            raise ValueError(("capacity_full", "متاسفانه ظرفیت این گروه تکمیل شده است."))
        # duplicate re-check under lock
        existing = Enrollment.objects.filter(student=student, session=session, status__in=Enrollment.ACTIVE_STATUSES).first()
        if existing:
            raise ValueError(("duplicate_enrollment", "شما قبلاً برای این گروه ثبت‌نام کرده‌اید.", existing.id))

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
        )
        EnrollmentEvent.objects.create(
            enrollment=enrollment,
            status="pending_payment",
            message="ثبت‌نام شما ایجاد شد و در انتظار پرداخت است.",
            actor=student,
        )
    return enrollment


def report_payment(enrollment, student):
    if enrollment.student_id != student.id:
        raise ValueError(("forbidden", "شما اجازه گزارش رسید برای این ثبت‌نام را ندارید."))
    # reload
    enrollment = Enrollment.objects.get(pk=enrollment.pk)
    if enrollment.status == "pending_review":
        return enrollment  # idempotent
    if enrollment.status != "pending_payment":
        raise ValueError(("conflict", "امکان گزارش فیش پرداخت در وضعیت فعلی ثبت‌نام وجود نیست."))
    enrollment.status = "pending_review"
    enrollment.save(update_fields=["status", "updated_at"])
    EnrollmentEvent.objects.create(
        enrollment=enrollment,
        status="pending_review",
        message="فیش پرداخت شما گزارش شد و در انتظار بررسی است.",
        actor=student,
    )
    return enrollment


def approve_enrollment(enrollment, admin):
    enrollment = Enrollment.objects.get(pk=enrollment.pk)
    if enrollment.status != "pending_review":
        raise ValueError(("conflict", "فقط ثبت‌نام‌های در انتظار بررسی قابل تایید هستند."))
    enrollment.status = "confirmed"
    enrollment.save(update_fields=["status", "updated_at"])
    EnrollmentEvent.objects.create(
        enrollment=enrollment,
        status="confirmed",
        message="پرداخت شما تایید شد و ثبت‌نام قطعی گردید.",
        actor=admin,
    )
    log_action(admin, "enrollment_approved", "enrollment", enrollment.id, f"Approved {enrollment.tracking_code}")
    return enrollment


def reject_enrollment(enrollment, admin):
    enrollment = Enrollment.objects.get(pk=enrollment.pk)
    if enrollment.status not in ("pending_payment", "pending_review"):
        raise ValueError(("conflict", "امکان رد این ثبت‌نام در وضعیت فعلی وجود ندارد."))
    enrollment.status = "rejected"
    enrollment.save(update_fields=["status", "updated_at"])
    EnrollmentEvent.objects.create(
        enrollment=enrollment,
        status="rejected",
        message="پرداخت شما رد شد.",
        actor=admin,
    )
    log_action(admin, "enrollment_rejected", "enrollment", enrollment.id, f"Rejected {enrollment.tracking_code}")
    return enrollment
