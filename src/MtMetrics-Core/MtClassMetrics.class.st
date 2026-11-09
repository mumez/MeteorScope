"
I compute simple size metrics for a single class: how many methods it defines, and how many instance variables it declares.

Responsibility:
- Report the number of methods defined directly on a class (#numberOfMethods)
- Report the number of instance variables declared directly on a class (#numberOfVariables)

Collaborators:
- Behavior / Class: the subject being measured

Public API and Key Messages:
- MtClassMetrics class >> on: aClass - creates a metrics instance for aClass
- #numberOfMethods - number of locally defined methods (inherited methods are not counted)
- #numberOfVariables - number of locally declared instance variables (inherited instance variables are not counted)

Example:
  metrics := MtClassMetrics on: OrderedCollection.
  metrics numberOfMethods.
  metrics numberOfVariables.

A metaclass (for example, Point class) can also be passed to on:. Since a metaclass is itself a Behavior, #numberOfMethods then reports the number of class-side methods, and #numberOfVariables reports the number of class instance variables:

  metrics := MtClassMetrics on: Point class.
  metrics numberOfMethods. ""class-side method count""
  metrics numberOfVariables. ""class instance variable count""

Internal Representation:
- targetClass - the Class or Metaclass being measured
"
Class {
	#name : 'MtClassMetrics',
	#superclass : 'Object',
	#instVars : [
		'targetClass'
	],
	#category : 'MtMetrics-Core',
	#package : 'MtMetrics-Core'
}

{ #category : 'instance creation' }
MtClassMetrics class >> on: aClass [
	^ self new
		targetClass: aClass;
		yourself
]

{ #category : 'accessing' }
MtClassMetrics >> numberOfMethods [
	^ self targetClass selectors size
]

{ #category : 'accessing' }
MtClassMetrics >> numberOfVariables [
	^ self targetClass instVarNames size
]

{ #category : 'accessing' }
MtClassMetrics >> targetClass [
	^ targetClass
]

{ #category : 'private' }
MtClassMetrics >> targetClass: aClass [
	targetClass := aClass
]
