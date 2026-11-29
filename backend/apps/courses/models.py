from django.db import models


class Course(models.Model):
    class Type(models.TextChoices):
        ONLINE = "online", "online"
        IN_PERSON = "in_person", "in_person"

    class Level(models.TextChoices):
        BEGINNER = "beginner", "beginner"
        INTERMEDIATE = "intermediate", "intermediate"
        ADVANCED = "advanced", "advanced"

    class Category(models.TextChoices):
        BAKING = "baking", "baking"
        DECORATION = "decoration", "decoration"
        FONDANT = "fondant", "fondant"
        DESSERT = "dessert", "dessert"

    slug = models.SlugField(max_length=120, unique=True)
    title = models.CharField(max_length=200)
    summary = models.TextField(blank=True)
    description = models.TextField(blank=True)
    cover_image = models.CharField(max_length=500, blank=True)
    gallery = models.JSONField(default=list, blank=True)
    type = models.CharField(max_length=20, choices=Type.choices, default=Type.ONLINE)
    level = models.CharField(max_length=20, choices=Level.choices, default=Level.BEGINNER)
    category = models.CharField(max_length=20, choices=Category.choices, default=Category.BAKING)
    price = models.IntegerField(default=0)
    duration_label = models.CharField(max_length=100, blank=True)
    instructor_name = models.CharField(max_length=200, blank=True)
    objectives = models.JSONField(default=list, blank=True)
    equipment = models.JSONField(default=list, blank=True)
    is_published = models.BooleanField(default=False)
    is_archived = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return self.title
