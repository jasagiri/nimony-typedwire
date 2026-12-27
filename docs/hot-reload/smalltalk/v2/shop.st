(Object << #DemoCart) slots: { #price . #discount }; package: 'Demo'; install.
(Object << #DemoShop) slots: { #count . #body . #calls . #stop }; sharedVariables: { #Own }; package: 'Demo'; install.

(Smalltalk at: #DemoCart) compile: 'initialize super initialize. price := 5' classified: 'demo'.
(Smalltalk at: #DemoCart) compile: 'price ^ price' classified: 'demo'.

(Smalltalk at: #DemoShop) compile: 'initialize super initialize. count := 0. stop := false. self clear' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'clear body := OrderedCollection new. calls := OrderedCollection new' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'count ^ count' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'own ^ Own' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'body ^ body' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'calls ^ calls' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'stopLoop stop := true' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'currentWord ^ ''new''' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'step count := count + 1. Own := (Own ifNil: [ 0 ]) + 1. ^ self currentWord' classified: 'demo'.
(Smalltalk at: #DemoShop) compile: 'run [ stop ] whileFalse: [ body add: ''new''. calls add: self currentWord. 10 milliSeconds wait ]' classified: 'demo'.
