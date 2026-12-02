import gunicorn


# Replace gunicorn's 'Server' HTTP header to avoid leaking info to attackers.
# gunicorn builds the header from SERVER. SERVER_SOFTWARE only goes into the
# WSGI environ, so setting that one leaves the header as "gunicorn".
gunicorn.SERVER = ""

# Load the app in the master process before forking the workers, which saves
# memory and worker startup time.
preload_app = True
