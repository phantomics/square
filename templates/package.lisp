;;;; test/package.lisp — Test package for MYPROJ.
;;;;
;;;; Square-conforming (see Spec.Square.md §5). Uses FiveAM for definition/running
;;;; and cl-hamcrest for composable, CLOS-aware assertions. The matchers come
;;;; from the phantomics cl-hamcrest fork (03b47a9 or later), not the Quicklisp
;;;; release (Spec.Square.md §3).

(defpackage #:myproj-tests
  (:use #:cl #:myproj)
  ;; Import FiveAM symbols explicitly to avoid package-lock conflicts with
  ;; symbols the system under test may export (Spec.Square.md §5).
  (:import-from #:fiveam
                #:def-suite #:in-suite #:def-test #:test
                #:is #:is-true #:is-false #:signals #:finishes
                #:pass #:fail
                #:explain! #:results-status #:run #:run!)
  (:import-from #:hamcrest/fiveam
                #:assert-that)
  (:import-from #:hamcrest/matchers
                #:has-all
                #:has-slots
                #:has-accessors
                #:has-plist-entries
                #:has-alist-entries
                #:has-hash-entries
                #:hasnt-plist-keys
                #:has-type
                #:instance-of
                #:has-length
                #:contains
                #:contains-in-any-order
                #:has-item
                #:has-items
                #:every-item
                #:any
                #:_)
  ;; Shadow any symbol that conflicts with MYPROJ. Name the conflict.
  ;; (:shadow #:label #:description #:body)   ; e.g. clash with cl:*
  (:export
   #:run-all-tests
   #:run-suite))
