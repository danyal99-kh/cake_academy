from django.db import models


class AcademySettings(models.Model):
    name = models.CharField(max_length=200, default="Cake Academy")
    description = models.TextField(blank=True)
    phone = models.CharField(max_length=50, blank=True)
    telegram_username = models.CharField(max_length=100, blank=True)
    bank_card_number = models.CharField(max_length=50, blank=True)
    cardholder_name = models.CharField(max_length=200, blank=True)
    address = models.TextField(blank=True)
    instagram = models.CharField(max_length=200, blank=True)
    telegram_channel = models.CharField(max_length=200, blank=True)
    hero_image = models.CharField(max_length=500, blank=True)
    about_image = models.CharField(max_length=500, blank=True)
    instructor_image = models.CharField(max_length=500, blank=True)
    workshop_image = models.CharField(max_length=500, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Academy Settings"

    def __str__(self):
        return self.name
