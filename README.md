# hikap

Toolkit-agnostic hiccup component engine and component runtime, built on the
standalone reakt reactive engine.

## Tests

    bb test
    jolt test

The JVM suite uses `clojure -M:test`; the `:test` alias points at the sibling
`../reakt` checkout.

## ClojureNative

`kmet.hikap.core` and `kmet.hikap.component` have native twins
(`core.jank`, `component.jank`) that mirror the JVM files function for
function; `alias.cljc` is shared source. jank has no records, protocols or
`reify` yet, so the object model differs:

- `ComponentFn` is a map handle (`:hikap/component-fn true`); backends test
  it with `engine/component-fn?` (the native `instance?`).
- A ref (`engine/ref`) is a map handle; read it with `engine/deref-ref`.
- The JVM engine told a props map from a spliced component with `record?`.
  Natively a component handle is a DSL-stamped map, a `ComponentFn`, or
  whatever the backend's `:component?` accepts, so **a native backend must
  supply `:component?`** for its own component handles.
- `track!` keeps an explicit registry instead of the weak registry; a
  component that ran `track!` is released by `remove-track-watches!` (call it
  from the component's dispose). There is no `sweep-dead-watches!`.
- Reactions are read with `kmet.reakt.core/deref-ref`.

Native suites (`jank --module-path src:test:../reakt/src run test/<file>`):
`native_alias.jank`, `native_core.jank` (ports `test_hikap_core.clj`),
`native_component.jank` (ports `test_hikap_component.clj`) and
`native_lifecycle.jank` (render, update and unmount with no stale
callbacks). `test/kmet/hikap/native_support.jank` is the fake backend.

### Qt backend

`kmet.hikap.qt` (`src/kmet/hikap/qt.jank`) renders hiccup into Qt Widgets
through [cljn-qt](../../cljn-qt): `[:QLabel {:text ...}]`,
`[:QPushButton {:on {:clicked f}}]`, `[:QWidget {:layout :vbox} ...]`. hikap's
keyed diff keeps widgets (typed text survives), patches props with
cljn-qt's own prop code, destroys removed elements, and `unmount!` releases
every widget and watch. See `docs/native-ui-backend.md` in the kmetia root for
why Qt was chosen (Tk is deferred).

```clojure
(qt/run! (fn []
           (def m (hqt/mount! (fn [_] [:QLabel {:text (str "n=" (r/tracked-deref n))}])))))
```

Test offscreen with `test/run_qt.sh` (or `bb native-qt` from the root); it
needs Qt 6 Widgets, `patchelf` for a Nix jank and the `cljn-qt` sibling. It
is not part of `bb native`. First backend limit: one mounted tree at a time
(the frame hook is global).

## License

Copyright © 2026 — present Marko Kocic <marko@euptera.com>

Licensed under the Eclipse Public License 2.0 ([EPL-2.0](LICENSE)).
