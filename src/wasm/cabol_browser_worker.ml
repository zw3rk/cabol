(** Browser entrypoint for the unified 5-language engine (Lane C Part 2).

    Registers, on [globalThis]:

    - [CabolWasmEngine.dispatch(jsonRequestString) -> jsonResponseString]
    - typed methods [compile] / [check] / [eval] / [test] / [dapStep]
      (thin JSON adapters over the same dispatch core)
    - [module.exports] when loaded as CommonJS

    and, when running inside a Web Worker, a standard
    [self.onmessage] / [self.postMessage] handler: each message is a
    JSON request string (or a structured-cloneable request object)
    and the reply is the JSON response string.

    All semantics live in [Cabol_browser_core]; this file is only the
    JS binding layer. In Node.js the worker-global check is false and
    only the [CabolWasmEngine] global is installed. *)

open Js_of_ocaml

let dispatch_js =
  Js.wrap_callback (fun (s : Js.js_string Js.t) ->
      Js.string (Cabol_browser_core.dispatch (Js.to_string s)))

let _ = Js.Unsafe.set Js.Unsafe.global "__cabol_dispatch" dispatch_js

(* [eval_string], not [pure_js_expr]: the latter is marked pure and
   js_of_ocaml dead-code-eliminates it when its value is unused, which
   silently dropped the whole engine installation below. *)
let _ =
  Js.Unsafe.eval_string
    {js|
(globalThis.CabolWasmEngine = {
  dispatch: function (s) { return globalThis.__cabol_dispatch(String(s)); },
  compile: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'compile', lang: lang, source: source, params: opts || {}})));
  },
  check: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'check', lang: lang, source: source, params: opts || {}})));
  },
  eval: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'eval', lang: lang, source: source, params: opts || {}})));
  },
  test: function (lang, source, opts) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'test', lang: lang, source: source, params: opts || {}})));
  },
  dapStep: function (req) {
    return JSON.parse(globalThis.__cabol_dispatch(JSON.stringify(
      {method: 'dapStep', params: req || {}})));
  }
});
if (typeof module !== 'undefined' && module && module.exports) {
  module.exports = globalThis.CabolWasmEngine;
}
if (typeof addEventListener === 'function' &&
    typeof importScripts === 'function') {
  addEventListener('message', function (e) {
    var d = e.data;
    var s = (typeof d === 'string') ? d : JSON.stringify(d);
    postMessage(globalThis.__cabol_dispatch(s));
  });
}
|js}
