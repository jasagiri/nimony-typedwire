"One image for all questions. The source of each version is compiled into the
running image, which is what accepting it in the browser does."
| out say fail load until ownBefore shop cart loop before after noSwap log mark has plain restarted session frame refusal changes |
out := Stdio stdout.
say := [ :key :answer :saw |
	out << key; << String tab; << answer; << String tab; << saw; lf; flush ].
fail := [ :what |
	Stdio stderr << what; lf; flush.
	Smalltalk exitFailure ].
noSwap := (OSEnvironment current at: 'NO_SWAP' ifAbsent: [ nil ]) notNil.
load := [ :version |
	Smalltalk compiler evaluate: (FileSystem workingDirectory / version / 'shop.st') contents ].
until := [ :condition :what | | end |
	end := DateAndTime now + 20 seconds.
	[ condition value ] whileFalse: [
		DateAndTime now > end ifTrue: [ fail value: 'the new code did not arrive: ' , what ].
		50 milliSeconds wait ] ].

load value: 'v1'.
out << 'pharo: ' << SystemVersion current version << ' (image build 830, 869e4afb96)'; lf.
shop := (Smalltalk at: #DemoShop) new.
cart := (Smalltalk at: #DemoCart) new.
loop := [ shop run ] forkAt: Processor activePriority - 1.
until value: [ shop body notEmpty ] value: 'the loop'.
shop step = 'old' ifFalse: [ fail value: 'not the first version' ].

log := (Smalltalk at: #EpMonitor) current log.
mark := log entries size.
before := shop count.
ownBefore := shop own.
noSwap ifFalse: [ load value: 'v2' ].
shop step = 'new' ifFalse: [ fail value: 'the new code did not arrive: v2' ].
say
	value: 'keeps-state'
	value: ((shop count > before and: [ cart price = 5 ])
		ifTrue: [ shop own > ownBefore ifTrue: [ 'yes' ] ifFalse: [ 'partly' ] ]
		ifFalse: [ 'no' ])
	value: 'the counter in the object went on from ' , before asString , ' to ' , shop count asString
		, ', a class variable that the replaced file declares and starts at 0 from ' , ownBefore asString , ' to ' , shop own asString
		, ', price ' , cart price asString.

has := cart class slotNames includes: #discount.
say
	value: 'new-fields'
	value: (has ifTrue: [ 'yes' ] ifFalse: [ 'no' ])
	value: (has
		ifTrue: [ 'the object made before has the instance variable, holding ' , (cart instVarNamed: 'discount') printString ]
		ifFalse: [ 'the object made before does not have the instance variable' ]).

"the loop: first as it is, then with its frame restarted as the debugger does
after a method was accepted there"
shop clear.
until value: [ shop body size > 20 ] value: 'the loop stopped'.
plain := shop body includes: 'new'.
loop suspend.
frame := loop suspendedContext findContextSuchThat: [ :c | c selector = #run ].
session := loop newDebugSessionNamed: 'loop' startedAt: loop suspendedContext.
session recompileMethodTo: ((Smalltalk at: #DemoShop) sourceCodeAt: #run) inContext: frame notifying: nil.
shop clear.
loop resume.
until value: [ shop body size > 20 ] value: 'the loop stopped after the restart'.
restarted := shop body includes: 'new'.
say
	value: 'loop-moves-on'
	value: (plain ifTrue: [ 'yes' ] ifFalse: [ restarted ifTrue: [ 'partly' ] ifFalse: [ 'no' ] ])
	value: 'after the method was compiled the running activation went on with the ' , (plain ifTrue: [ 'new' ] ifFalse: [ 'old' ])
		, ' body (the method it sends was new); after the debugger restarted its frame it ran the ' , (restarted ifTrue: [ 'new' ] ifFalse: [ 'old' ]) , ' body'.

"way back: revert, newest first, what was logged while v2 was loaded"
changes := (log entries copyFrom: mark + 1 to: log entries size)
	collect: [ :e | e content ] thenSelect: [ :c | c isCodeChange ].
before := shop count.
changes reverseDo: [ :c | c asRevertedCodeChange applyCodeChange ].
after := shop step.
say
	value: 'way-back'
	value: ((after = 'old' and: [ shop count > before ])
		ifTrue: [ (cart class slotNames includes: #discount) ifTrue: [ 'partly' ] ifFalse: [ 'yes' ] ]
		ifFalse: [ 'no' ])
	value: 'reverting the ' , changes size asString , ' logged changes (Epicea) gave the ' , after , ' method, the counter at '
		, shop count asString , ', and the instance variable added by v2 is '
		, ((cart class slotNames includes: #discount) ifTrue: [ 'still there' ] ifFalse: [ 'gone' ]).

refusal := nil.
[ noSwap ifFalse: [ load value: 'misfit' ] ] on: Error do: [ :e | refusal := e messageText ].
refusal ifNil: [ shop step = 'misfit' ifFalse: [ fail value: 'the new code did not arrive: misfit' ] ].
say
	value: 'refuses-misfit'
	value: (refusal ifNil: [ 'no' ] ifNotNil: [ 'yes' ])
	value: (refusal
		ifNil: [ 'accepted: the old object holds ' , cart price printString , ' and a new one ' , (Smalltalk at: #DemoCart) new price printString ]
		ifNotNil: [ 'refused: ' , refusal ]).

shop stopLoop.
Smalltalk exitSuccess.
