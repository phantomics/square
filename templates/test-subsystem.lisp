;;;; test/test-widgets.lisp — Widget construction, validation, and lifecycle.
;;;;
;;;; Pure unit tests — no threads, no I/O. (State the file's PURITY here so a
;;;; reader knows what the tests may assume; Square.md §8.)

(in-package #:myproj-tests)
(in-suite widgets)

;;; File-local helpers used only within this file live at the top as plain
;;; DEFUNs (Square.md §8). Cross-file helpers belong in helpers.lisp.

(defun expected-label (name size)
  "The label a widget of NAME and SIZE should render to."
  (format nil "~a[~d]" name size))

;;; ------------------------------------------------------------
;;; Construction
;;; ------------------------------------------------------------

(def-test widget-defaults ()
  "A freshly-made widget carries its given name and size, and is not sealed."
  (let ((w (make-instance 'myproj:widget :name "Alpha" :size 5)))
    ;; Structured/CLOS subject -> assert-that + has-slots (Square.md §3, §9).
    (assert-that w
      (has-slots 'myproj:name "Alpha"
                 'myproj:size 5
                 'myproj:sealed-p nil))))

(def-test widget-label-renders ()
  "A widget's label is its name followed by its size in brackets."
  (let ((w (make-instance 'myproj:widget :name "Beta" :size 2)))
    ;; Scalar equality -> is (Square.md §3, §9).
    (is (string= (expected-label "Beta" 2)
                 (myproj:widget-label w)))))

;;; ------------------------------------------------------------
;;; Validation
;;; ------------------------------------------------------------

(def-test widget-rejects-negative-size ()
  "Constructing a widget with a negative size signals INVALID-SIZE."
  (signals myproj:invalid-size
    (make-instance 'myproj:widget :name "Bad" :size -1)))

(def-test widget-zero-size-is-empty ()
  "A zero-size widget reports itself empty."
  (let ((w (make-instance 'myproj:widget :name "Empty" :size 0)))
    (is-true (myproj:widget-empty-p w))))

;;; ------------------------------------------------------------
;;; Lifecycle (isolated via the store fixture; Square.md §7)
;;; ------------------------------------------------------------

(def-test widget-persists-and-loads ()
  "A widget put into the store can be fetched back by name, unchanged."
  (with-clean-store ()
    (make-test-widget :name "Gamma" :size 7)
    (assert-that (myproj:store-get *test-store* "Gamma")
      (has-slots 'myproj:name "Gamma" 'myproj:size 7))))

(def-test widget-list-contents ()
  "The store lists exactly the widgets put into it, order-independent."
  (with-clean-store ()
    (make-test-widget :name "One" :size 1)
    (make-test-widget :name "Two" :size 2)
    (is (= 2 (length (myproj:store-list *test-store*))))
    (assert-that (mapcar #'myproj:widget-label (myproj:store-list *test-store*))
      (contains-in-any-order "One[1]" "Two[2]"))))
