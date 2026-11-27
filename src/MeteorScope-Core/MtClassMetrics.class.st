"
I compute simple size metrics for a single class: how many methods it defines, how many instance variables it declares, and how deep it sits in the inheritance chain.

Responsibility:
- Report the number of methods defined directly on a class (#numberOfMethods)
- Report the number of instance variables declared directly on a class (#numberOfVariables)
- Report how many superclasses stand above a class in its inheritance chain (#inheritanceDepth)
- Collect all of the above into an MtMetricsResults of type #class (#collectAll, inherited from MtMetrics)

Collaborators:
- Behavior / Class: the subject being measured
- MtMetricsResults: created with our #resultsType (#class) as its type

Public API and Key Messages:
- MtClassMetrics class >> on: aClass - creates a metrics instance for aClass
- #numberOfMethods - number of locally defined methods (inherited methods are not counted)
- #numberOfVariables - number of locally declared instance variables (inherited instance variables are not counted)
- #inheritanceDepth - number of superclasses above the class, i.e. aClass allSuperclasses size
- #collectAll - an MtMetricsResults (type #class) holding {metric selector -> value} for every metric above

Example:
  metrics := MtClassMetrics on: OrderedCollection.
  metrics numberOfMethods.
  metrics numberOfVariables.
  metrics inheritanceDepth.
  metrics collectAll.

A metaclass (for example, Point class) can also be passed to on:. Since a metaclass is itself a Behavior, #numberOfMethods then reports the number of class-side methods, and #numberOfVariables reports the number of class instance variables:

  metrics := MtClassMetrics on: Point class.
  metrics numberOfMethods. ""class-side method count""
  metrics numberOfVariables. ""class instance variable count""

Internal Representation:
- targetClass - the Class or Metaclass being measured
"
Class {
	#name : 'MtClassMetrics',
	#superclass : 'MtMetrics',
	#instVars : [
		'targetClass'
	],
	#category : 'MeteorScope-Core',
	#package : 'MeteorScope-Core'
}

{ #category : 'instance creation' }
MtClassMetrics class >> on: aClass [
	^ self new
		targetClass: aClass;
		yourself
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfMethods [
	^ self targetClass selectors size
]

{ #category : 'metrics' }
MtClassMetrics >> numberOfVariables [
	^ self targetClass instVarNames size
]

{ #category : 'metrics' }
MtClassMetrics >> inheritanceDepth [
	^ self targetClass allSuperclasses size
]

{ #category : 'accessing' }
MtClassMetrics >> targetClass [
	^ targetClass
]

{ #category : 'private' }
MtClassMetrics >> targetClass: aClass [
	targetClass := aClass
]

{ #category : 'constants' }
MtClassMetrics >> resultsType [
	^ #class
]
