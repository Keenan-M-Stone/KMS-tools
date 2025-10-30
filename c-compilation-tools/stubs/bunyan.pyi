'''
    Name:   bunyan.py
    Author: Keenan Stone
    Date:   7/19/23
    Desc:
        Thread safe module for logging messages and errors.
    Plan:
        Make `setup_logger` take enum or something, so we don't have to import 
        logging module in external scripts.
'''
import logging
import multiprocessing
import queue
import sys
import threading
from typing import Optional, Union, TypeVar, Any

#T_CBun = TypeVar('T_CBun', bound = 'BunyanLogger')

# Custom logging handler that uses a queue to make logging thread-safe.
# Allows for logging from multiple threads and processes without blocking.
class QueueHandler(logging.Handler):
    def __init__(self, log_queue: Any):
        ...

    def emit(self, record: logging.LogRecord) -> None:
        ...

# Wrapper for the logger that uses a common configuration pattern
class BunyanLogger:
    def __init__(self, log_file_path: str = "Bunyan_TraceMessage_Output.txt", log_to_console: bool = False):
        ...

    # Convenience function for setting system configurations.
    def override_excepthook(self) -> None:
        ...
        def custom_excepthook(type: Any, value: Any, traceback: Any) -> None:
            ...

    # Accessors
    def get(self) -> logging.Logger:
        ...

    def get_log_path(self) -> str:
        ...

    # Convenience function for logging errors when parallelized
    def ASSERT(self, fIsGood: bool = False, szMessage: str = "Unspecified") -> None:
        ...

    # Convenience function for logging messages when parallelized
    def LOG(self, szMessage: str) -> None:
        ...

# -----------------------------------------------------------------------------------------------------------
# Set up a logger to log messages to a file and/or the console.
# Returns the configured logger.
def setup_logger(
    log_file: Optional[str] = None,
    log_to_console: bool = True,
    log_level: int = logging.INFO,
    log_format: Optional[logging.Formatter] = None
) -> logging.Logger:
    ...
    def log_worker() -> None:
        ...

# ==============================================
# Global log variable:
bun: Any = BunyanLogger()
