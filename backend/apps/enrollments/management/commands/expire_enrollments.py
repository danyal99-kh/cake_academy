from django.core.management.base import BaseCommand

from apps.enrollments import services


class Command(BaseCommand):
    help = "Expire stale enrollments"

    def handle(self, *args, **options):
        services.expire_stale_enrollments()
        self.stdout.write("done")
