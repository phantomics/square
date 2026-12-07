;;;; test/helpers.lisp — Suite hierarchy, runners, and fixtures for MYPROJ.
;;;;
;;;; Square-conforming (see Spec.Square.md §6, §7, §11). This file defines the whole
;;;; suite hierarchy in one place, the two exported runner functions, and the
;;;; fixtures every test file draws on. It MUST load after package.lisp and
;;;; before any test-*.lisp file.

(in-package #:myproj-tests)

;;; ============================================================
;;; Suite hierarchy  (Spec.Square.md §6)
;;; ============================================================
;;;
;;; One root suite named for the project; one described child suite per
;;; subsystem; slow tests segregated into a *-slow suite.

(def-suite myproj
  :description "Root suite for all MYPROJ tests")

(def-suite widgets
  :description "Widget construction, validation, and lifecycle"
  :in myproj)

(def-suite gadgets
  :description "Gadget assembly and wire-format encoding"
  :in myproj)

(def-suite gadgets-slow
  :description "Long-running gadget stress tests (excluded by :skip-slow)"
  :in myproj)

;;; ============================================================
;;; Test runners  (Spec.Square.md §11)
;;; ============================================================
;;;
;;; Both follow the canonical shape: run -> explain! -> results-status,
;;; returning a boolean so they can gate CI.

(defun run-all-tests (&key skip-slow)
  "Run all MYPROJ test suites. Return T if all pass.
When SKIP-SLOW is true, omit the *-slow suites."
  (let ((results (if skip-slow
                     ;; Run each fast child suite; omit the slow ones.
                     (loop for suite in '(widgets gadgets)
                           nconc (run suite))
                     (run 'myproj))))
    (explain! results)
    (results-status results)))

(defun %resolve-suite-name (name)
  "Resolve a suite NAME (keyword, string, or symbol) to the interned symbol."
  (etypecase name
    (keyword (find-symbol (symbol-name name) :myproj-tests))
    (string  (find-symbol (string-upcase name) :myproj-tests))
    (symbol  name)))

(defun run-suite (suite-name)
  "Run a single named suite. Accept a keyword, string, or symbol.
Return T if all pass."
  (let ((results (run (%resolve-suite-name suite-name))))
    (explain! results)
    (results-status results)))

;;; ============================================================
;;; State fixtures  (Spec.Square.md §7)
;;; ============================================================
;;;
;;; Two canonical isolation forms. Use the reset-macro when the subsystem
;;; carries global state; use the binding-macro when a fresh object suffices.

(defvar *test-store* nil
  "Bound to a fresh in-memory store within WITH-CLEAN-STORE.")

(defmacro with-clean-store ((&optional (var '*test-store*)) &body body)
  "Run BODY with a fresh in-memory store bound to VAR.
Ensures complete isolation between tests."
  `(let ((,var (make-instance 'myproj:memory-store)))
     ,@body))

;;; When the subsystem instead mutates globals, reset them before AND after,
;;; so a previous test's crash cannot poison the next:
;;
;; (defun %reset-registry ()
;;   (clrhash myproj::*registry*))
;;
;; (defmacro with-clean-registry (&body body)
;;   "Run BODY against a fresh registry, cleaning up before and after."
;;   `(unwind-protect
;;        (progn (%reset-registry) ,@body)
;;      (%reset-registry)))

;;; ============================================================
;;; Factories  (Spec.Square.md §7)
;;; ============================================================

(defun make-test-widget (&key (store *test-store*)
                              (name "Test Widget")
                              (size 3))
  "Create (and, if STORE, persist) a valid widget with sensible defaults.
Return the widget."
  (let ((widget (make-instance 'myproj:widget :name name :size size)))
    (when store
      (myproj:store-put store widget))
    widget))

;;; ============================================================
;;; Async polling  (Spec.Square.md §7)
;;; ============================================================
;;;
;;; Never test async behavior with a bare SLEEP-then-assert; poll to a timeout.

(defun wait-for-predicate (predicate &key (timeout 5) (interval 0.1))
  "Poll PREDICATE until it returns true or TIMEOUT seconds elapse.
Return T on success, NIL on timeout."
  (let ((deadline (+ (get-internal-real-time)
                     (* timeout internal-time-units-per-second))))
    (loop
      (when (funcall predicate) (return t))
      (when (>= (get-internal-real-time) deadline) (return nil))
      (sleep interval))))

;;; ============================================================
;;; Resource wrappers  (Spec.Square.md §7)
;;; ============================================================
;;;
;;; Acquire, bind, run, release under unwind-protect. Example: a UDP socket.
;;
;; (defmacro with-udp-receiver ((socket port) &body body)
;;   "Bind SOCKET to a datagram socket on an ephemeral loopback port, and PORT
;; to that port, for the duration of BODY."
;;   `(let ((,socket (usocket:socket-connect
;;                    nil nil :protocol :datagram
;;                    :element-type '(unsigned-byte 8)
;;                    :local-host "127.0.0.1" :local-port 0)))
;;      (unwind-protect
;;           (let ((,port (usocket:get-local-port ,socket)))
;;             ,@body)
;;        (usocket:socket-close ,socket))))

;;; ============================================================
;;; Domain builders  (Spec.Square.md §7)
;;; ============================================================
;;;
;;; Small helpers so tests express intent, not boilerplate. Example: bytes.

(defun octets (&rest bytes)
  "Build an (unsigned-byte 8) vector from BYTES."
  (make-array (length bytes) :element-type '(unsigned-byte 8)
                             :initial-contents bytes))
