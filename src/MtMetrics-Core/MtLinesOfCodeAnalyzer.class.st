"
I compute the lines-of-code of a compiled method, delegating to the Pharo kernel's built-in approximate LOC counter.

Responsibility:
- Report the approximate number of lines of code for a single CompiledMethod (signature and body lines, including comments, excluding blank lines)

Collaborators:
- CompiledMethod: supplies the #linesOfCode measurement

Public API and Key Messages:
- MtLinesOfCodeAnalyzer class >> linesOfCodeOf: aCompiledMethod - convenience to measure one method
- #linesOfCodeOf: aCompiledMethod - returns the lines-of-code count as an Integer

Example:
  MtLinesOfCodeAnalyzer linesOfCodeOf: (ClassA >> #methodA).

A class-side method also works, since it is itself a CompiledMethod installed on the metaclass:

  MtLinesOfCodeAnalyzer linesOfCodeOf: (ClassA class >> #methodA).

Internal Representation:
- (stateless; all computation happens through the CompiledMethod passed as a method argument)
"
Class {
	#name : 'MtLinesOfCodeAnalyzer',
	#superclass : 'Object',
	#category : 'MtMetrics-Core',
	#package : 'MtMetrics-Core'
}

{ #category : 'instance creation' }
MtLinesOfCodeAnalyzer class >> linesOfCodeOf: aCompiledMethod [
	^ self new linesOfCodeOf: aCompiledMethod
]

{ #category : 'accessing' }
MtLinesOfCodeAnalyzer >> linesOfCodeOf: aCompiledMethod [
	^ aCompiledMethod linesOfCode
]
