from fastapi import FastAPI

from app.errors import register_error_handlers
from app.log_filters import install_access_log_filter
from app.routers import persons

install_access_log_filter()

app = FastAPI(title="Asiakasrekisteri")
register_error_handlers(app)
app.include_router(persons.router)


@app.get("/health")
def health():
    return {"status": "ok"}
