#'''
from typing import Any

def loads(
    str: Any,
    ignore: Any | None = None,
    **kwds: Any
) -> Any:
    ...
    
def dumps(
    obj: Any,
    protocol: Any | None = None,
    byref: Any | None = None,
    fmode: Any | None = None,
    recurse: Any | None = None,
    **kwds: Any
) -> bytes:
    ...


#'''