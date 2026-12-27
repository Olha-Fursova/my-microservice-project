from django.shortcuts import render
from django.db import connection

from .models import Visit

# Create your views here.

def index(request):
  Visit.objects.create()

  with connection.cursor() as cursor:
    cursor.execute("Select version();")
    database_version = cursor.fetchone()[0]

  context = {
    "database_version": database_version,
    "visits": Visit.objects.count(),
  }

  return render(request, "core/index.html", context)