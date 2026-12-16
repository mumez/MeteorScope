"
I compute size metrics for a single package: how many classes and methods it holds (extensions included), how many classes it extends, how many extension methods it adds, and how many lines of code it holds. Figures for defined classes/methods only can be derived by subtraction, e.g. numberOfClasses - numberOfExtendedClasses.

Responsibility:
- Report the total lines of code of every method the package owns, extension methods included (#linesOfCode)
- Report the number of classes the package defines or extends (#numberOfClasses)
- Report the number of methods, instance side and class side, the package owns, extension methods included (#numberOfMethods)
- Report the number of classes defined elsewhere that the package extends (#numberOfExtendedClasses)
- Report the number of extension methods the package adds to classes defined elsewhere (#numberOfExtensionMethods)
- Collect all of the above into an MtMetricsResults of type #package (#collectAll, inherited from MtMetrics)

Collaborators:
- Package: the subject being measured, supplying #definedOrExtendedClasses, #extendedClasses, #extensionMethods, and #methods
- CompiledMethod: supplies #linesOfCode for each method
- MtMetricsResults: created with our #resultsType (#package) and #subject

Public API and Key Messages:
- MtPackageMetrics class >> on: aPackage - creates a metrics instance for aPackage
- #linesOfCode - sum of the approximate lines of code of all methods in the package, extension methods included
- #numberOfClasses - number of classes defined or extended in the package; a class extended on both sides counts once
- #numberOfMethods - number of methods (instance side and class side) the package owns, extension methods included; methods other packages add to its classes are not counted
- #numberOfExtendedClasses - number of classes from other packages that the package extends; a class extended on both sides counts once
- #numberOfExtensionMethods - number of extension methods (instance side and class side)
- #subject - the measured Package
- #collectAll - an MtMetricsResults (type #package) holding {metric selector -> value} for every metric above

Example:
  metrics := MtPackageMetrics on: 'MeteorScope-Core' asPackage.
  metrics linesOfCode.
  metrics numberOfClasses.
  metrics numberOfMethods.
  metrics numberOfExtendedClasses.
  metrics numberOfExtensionMethods.
  metrics collectAll.

Internal Representation:
- targetPackage - the Package being measured
"
Class {
	#name : 'MtPackageMetrics',
	#superclass : 'MtMetrics',
	#instVars : [
		'targetPackage'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtPackageMetrics class >> on: aPackage [
	^ self new
		targetPackage: aPackage;
		yourself
]

{ #category : 'metrics' }
MtPackageMetrics >> linesOfCode [
	^ self targetPackage methods
		inject: 0
		into: [ :sum :each | sum + each linesOfCode ]
]

{ #category : 'metrics' }
MtPackageMetrics >> numberOfClasses [
	^ self targetPackage definedOrExtendedClasses size
]

{ #category : 'metrics' }
MtPackageMetrics >> numberOfMethods [
	^ self targetPackage methods size
]

{ #category : 'metrics' }
MtPackageMetrics >> numberOfExtendedClasses [
	^ self targetPackage extendedClasses size
]

{ #category : 'metrics' }
MtPackageMetrics >> numberOfExtensionMethods [
	^ self targetPackage extensionMethods size
]

{ #category : 'accessing' }
MtPackageMetrics >> targetPackage [
	^ targetPackage
]

{ #category : 'accessing' }
MtPackageMetrics >> subject [
	^ self targetPackage
]

{ #category : 'private' }
MtPackageMetrics >> targetPackage: aPackage [
	targetPackage := aPackage
]

{ #category : 'constants' }
MtPackageMetrics >> resultsType [
	^ #package
]
