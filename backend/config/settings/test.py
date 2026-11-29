from .development import *
# Disable throttling effectively
REST_FRAMEWORK["DEFAULT_THROTTLE_RATES"] = {
    "anon": "10000/min",
    "user": "10000/min",
    "auth": "10000/min",
    "upload": "10000/min",
}
# Use faster password hasher? keep default
