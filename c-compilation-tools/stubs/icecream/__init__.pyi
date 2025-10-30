from typing import TypeVar, Optional, Callable, Any

# -------------------------------------------------------------------------------------------------
# Local Datatypes
# -------------------------------------------------------------------------------------------------
T_CIceCreamDebugger = TypeVar('T_CIceCreamDebugger', bound='IceCreamDebugger')

# -------------------------------------------------------------------------------------------------
# Free Functions
# -------------------------------------------------------------------------------------------------
def colorizedStderrPrint(s: Any) -> None:
    ...

def argumentToString(obj: Any) -> str:
    ...

# -------------------------------------------------------------------------------------------------
# Classes and Templates
# -------------------------------------------------------------------------------------------------
class IceCreamDebugger:
    _pairDelimiter: str
    lineWrapWidth: int
    contextDelimiter: str

    def __init__(self,
                 prefix: Optional[str],
                 outputFunction: Optional[Callable[..., Any]],
                 argToStringFunction: Optional[Callable[..., Any]],
                 includeContext: Optional[bool],
                 contextAbsPath: Optional[bool]):
        # Assign a default value or handle it based on your requirements
        self.prefix:              str = prefix or ""
        self.includeContext:      bool = includeContext or False
        self.outputFunction:      Callable[..., Any] = outputFunction or colorizedStderrPrint
        self.argToStringFunction: Callable[..., Any] = argToStringFunction or argumentToString
        self.contextAbsPath:      bool = contextAbsPath or False

    def __call__(self, *args: Any) -> Optional[T_CIceCreamDebugger]:
        ...

    def format(self, *args: Any) -> str:
        ...

    def _format(self, callFrame: Any, *args: Any) -> None:
        ...

    def _formatArgs(self, callFrame: Any, callNode: Any, prefix: Any, context: Any, args: Any) -> str:
        ...

    def _constructArgumentOutput(self, prefix: Any, context: Any, pairs: list[tuple[Any]]) -> str:
        ...

    def _formatContext(self, callFrame: Any, callNode: Any) -> str:
        ...

    def _formatTime(self) -> str:
        ...

    def _getContext(self, callFrame: Any, callNode: Any) -> tuple[str, int, str]:
        ...

    def enable(self) -> None:
        ...

    def disable(self) -> None:
        ...

    def configureOutput(self,
                        prefix: Any,
                        outputFunction: Any,
                        argToStringFunction: Any,
                        includeContext: Any,
                        contextAbsPath: Any
                        ) -> None:
        ...

    
# -------------------------------------------------------------------------------------------------
# Main Callables
# -------------------------------------------------------------------------------------------------
# Define ic as a callable, which takes optional arguments and returns None
ic: Callable[[Optional[Any]], T_CIceCreamDebugger]