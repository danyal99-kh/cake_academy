from django.urls import include, path

from apps.accounts import views as account_views
from apps.academy_settings import views as settings_views
from apps.courses import views as course_views
from apps.enrollments import views as enrollment_views
from apps.media import views as media_views
from apps.sessions import views as session_views

urlpatterns = [
    path("auth/", include("apps.accounts.urls")),
    path("courses/", course_views.PublicCourseListView.as_view(), name="public-courses"),
    path("courses/<slug:slug>/", course_views.PublicCourseDetailView.as_view(), name="public-course-detail"),
    path("enrollments/", enrollment_views.CreateEnrollmentView.as_view(), name="create-enrollment"),
    path("enrollments/mine/", enrollment_views.MyEnrollmentsView.as_view(), name="my-enrollments"),
    path("enrollments/<int:pk>/", enrollment_views.EnrollmentDetailView.as_view(), name="enrollment-detail"),
    path("enrollments/<int:pk>/report-payment/", enrollment_views.ReportPaymentView.as_view(), name="report-payment"),
    path("settings/public/", settings_views.PublicSettingsView.as_view(), name="public-settings"),

    path("admin/students/count/", account_views.StudentCountView.as_view(), name="student-count"),
    path("admin/dashboard/", enrollment_views.AdminDashboardView.as_view(), name="admin-dashboard"),
    path("admin/courses/", course_views.AdminCourseListView.as_view(), name="admin-courses"),
    path("admin/courses/<int:pk>/", course_views.AdminCourseDetailView.as_view(), name="admin-course-detail"),
    path("admin/courses/<int:pk>/publish/", course_views.AdminCoursePublishView.as_view(), name="admin-course-publish"),
    path("admin/courses/<int:pk>/archive/", course_views.AdminCourseArchiveView.as_view(), name="admin-course-archive"),
    path("admin/sessions/", session_views.AdminSessionListView.as_view(), name="admin-sessions"),
    path("admin/sessions/<int:pk>/", session_views.AdminSessionDetailView.as_view(), name="admin-session-detail"),
    path("admin/sessions/<int:pk>/registration/", session_views.AdminSessionRegistrationView.as_view(), name="admin-session-registration"),
    path("admin/enrollments/", enrollment_views.AdminEnrollmentListView.as_view(), name="admin-enrollments"),
    path("admin/enrollments/<int:pk>/", enrollment_views.AdminEnrollmentDetailView.as_view(), name="admin-enrollment-detail"),
    path("admin/enrollments/<int:pk>/approve/", enrollment_views.AdminApproveEnrollmentView.as_view(), name="admin-approve"),
    path("admin/enrollments/<int:pk>/reject/", enrollment_views.AdminRejectEnrollmentView.as_view(), name="admin-reject"),
    path("admin/settings/", settings_views.AdminSettingsView.as_view(), name="admin-settings"),
    path("admin/uploads/images/", media_views.ImageUploadView.as_view(), name="admin-upload-image"),
]
