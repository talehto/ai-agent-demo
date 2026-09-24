"""Keep personal data out of the server's access log (requirements.md 6).

Uvicorn logs every request line, including the query string (search values such
as names) and the customer number in the path. This filter removes the query
string and masks the customer number before the line is written.
"""

import logging
import re

_PERSON_PATH_RE = re.compile(r"(/persons/)[^/?]+")


class RedactAccessLogFilter(logging.Filter):
    def filter(self, record: logging.LogRecord) -> bool:
        # uvicorn.access args: (client_addr, method, path_with_query, http_version, status)
        if isinstance(record.args, tuple) and len(record.args) >= 3:
            args = list(record.args)
            path = str(args[2]).split("?", 1)[0]
            args[2] = _PERSON_PATH_RE.sub(r"\1{customer_number}", path)
            record.args = tuple(args)
        return True


def install_access_log_filter() -> None:
    access_logger = logging.getLogger("uvicorn.access")
    if not any(isinstance(f, RedactAccessLogFilter) for f in access_logger.filters):
        access_logger.addFilter(RedactAccessLogFilter())
