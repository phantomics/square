;;; compass.sexp — Compass project manifest
;;;
;;; Written by compass init. Read with a restricted reader: strings, integers,
;;; keywords, and lists only. Other keys, such as :commands, may be added by
;;; hand (Compass §5, §22).

(:namespaces ("SQUARE")
 :doc-directory "doc/"
 :federation ((:namespace "COMPASS" :path "../../lisp/compass"))
 :stewards ((:namespace "SQUARE" :steward "Andrew Sengul" :approval :solo)))
