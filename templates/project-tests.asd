;;;; myproj-tests.asd — Test system for MYPROJ.
;;;;
;;;; Square-conforming (see Spec.Square.md §11). A SEPARATE test system: depends on
;;;; the project plus FiveAM and cl-hamcrest; serial component order package ->
;;;; helpers -> test-*; test-op runs the suite via run-all-tests.
;;;;
;;;; This template shows the sibling `<project>-tests` form. The secondary
;;;; `<project>/test` form (a second defsystem inside the main .asd) is equally
;;;; conforming — pick one and be consistent within the project.
;;;;
;;;; "hamcrest/fiveam" is provided by the phantomics fork of cl-hamcrest, at
;;;; 03b47a9 or later (Spec.Square.md §3, §11). The Quicklisp release lacks it, so the
;;;; fork must be where ASDF finds it (local-projects or an ocicl checkout).
;;;;
;;;; The MAIN system links here with:
;;;;   :in-order-to ((asdf:test-op (asdf:test-op #:myproj-tests)))
;;;; so that (asdf:test-system :myproj) runs the suite.

(asdf:defsystem #:myproj-tests
  :description "Test suite for MYPROJ (FiveAM + cl-hamcrest)."
  :author "Your Name"
  :license "BSD"
  :depends-on ("myproj" "fiveam" "hamcrest/fiveam")
  :serial t
  :components ((:module "test"
                :serial t
                :components ((:file "package")
                             (:file "helpers")
                             (:file "test-widgets")
                             (:file "test-gadgets"))))
  :perform (asdf:test-op (o s)
             (uiop:symbol-call '#:myproj-tests '#:run-all-tests)))
