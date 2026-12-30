

# Mocks create attributes on access and keep them outside `__dict__`. pytest 9.2
# therefore treats a patched mock attribute as previously absent and deletes it
# on undo, after which the mock raises AttributeError for every later test in the
# same process. Record the value that the mock returned instead.
from unittest.mock import NonCallableMock

from _pytest.monkeypatch import NOTSET, derive_importpath

_original_setattr = pytest.MonkeyPatch.setattr


def _setattr_restoring_mocks(self, target, name, value=NOTSET, raising=True):
    __tracebackhide__ = True
    if isinstance(target, str) and value is NOTSET:
        value = name
        name, target = derive_importpath(target, raising)
    if not isinstance(target, NonCallableMock):
        return _original_setattr(self, target, name, value, raising)
    previous = getattr(target, name, NOTSET)
    _original_setattr(self, target, name, value, raising)
    self._setattr[-1] = (target, name, previous)


pytest.MonkeyPatch.setattr = _setattr_restoring_mocks
