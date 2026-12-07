from django.core.management.base import BaseCommand


class Command(BaseCommand):
    help = "No-op: enrollment expiry has been removed. Pending enrollments never auto-expire."

    def handle(self, *args, **options):
        self.stdout.write("enrollment expiry is disabled; nothing to do.")