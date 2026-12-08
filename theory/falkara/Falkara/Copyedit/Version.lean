/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Falkara.Copyedit.Word

/-!
# Version

The module defines a version that a project releases as a version that Semantic Versioning 2.0.0
calls valid, a version core of three numbers with an optional pre-release and optional build
metadata, as rule L-ORT-7 of the copyediting rules requires of every version that a text states.

## Implementation Notes

The conditions read a version as a list of characters, as the kernel of Lean reduces a list and
gets stuck on the functions of a string that walk its bytes.

A version splits into its version core before the first hyphen-minus or plus sign, its pre-release
from that hyphen-minus to the first plus sign, and its build metadata from that plus sign, as a
number of the version core holds neither, and an identifier holds no plus sign. A plus sign or a
hyphen-minus with nothing after it gives an empty identifier, which no identifier is.

A text that names a version with a prefix, such as {lit}`v1.2.3`, is no version, as the grammar of
Semantic Versioning 2.0.0 takes none.
-/

@[expose] public section

namespace Falkara.Copyedit

/-- Tells whether a character is an identifier character, an ASCII letter, an ASCII digit, or a
hyphen-minus.

{cite "prestonwerner2013semantic"}[Backus–Naur Form Grammar for Valid SemVer Versions] -/
def isIdentifierCharacter (character : Char) : Bool :=
  character.isAlphanum || character == '-'

/-- Tells whether an identifier is a numeric identifier, zero or a positive digit followed by
digits, which leaves out every number with a leading zero.

{cite "prestonwerner2013semantic"}[Backus–Naur Form Grammar for Valid SemVer Versions] -/
def isNumericIdentifier : List Char → Bool
  | [] => false
  | ['0'] => true
  | first :: rest => first != '0' && (first :: rest).all Char.isDigit

/-- Tells whether an identifier is an alphanumeric identifier, identifier characters of which at
least one is no digit.

{cite "prestonwerner2013semantic"}[Backus–Naur Form Grammar for Valid SemVer Versions] -/
def isAlphanumericIdentifier (identifier : List Char) : Bool :=
  identifier.all isIdentifierCharacter && identifier.any fun character ↦ !character.isDigit

/-- Tells whether an identifier is a pre-release identifier, an alphanumeric identifier or a
numeric identifier.

{cite "prestonwerner2013semantic"}[9] -/
def isPreReleaseIdentifier (identifier : List Char) : Bool :=
  isAlphanumericIdentifier identifier || isNumericIdentifier identifier

/-- Tells whether an identifier is a build identifier, one or more identifier characters, as a
build identifier may hold a leading zero.

{cite "prestonwerner2013semantic"}[10] -/
def isBuildIdentifier (identifier : List Char) : Bool :=
  !identifier.isEmpty && identifier.all isIdentifierCharacter

/-- Tells whether a version core is three numeric identifiers, the major, the minor, and the patch
version, separated by periods.

{cite "prestonwerner2013semantic"}[2] -/
def isVersionCore (core : List Char) : Bool :=
  match splitBy (· == '.') core with
  | [major, minor, patch] =>
    isNumericIdentifier major && isNumericIdentifier minor && isNumericIdentifier patch
  | _ => false

/-- Tells whether the characters after the version core are absent or a hyphen-minus followed by
pre-release identifiers separated by periods.

{cite "prestonwerner2013semantic"}[9] -/
def isPreRelease : List Char → Bool
  | [] => true
  | '-' :: identifiers => (splitBy (· == '.') identifiers).all isPreReleaseIdentifier
  | _ => false

/-- Tells whether the characters from the first plus sign of a version are absent or a plus sign
followed by build identifiers separated by periods.

{cite "prestonwerner2013semantic"}[10] -/
def isBuildMetadata : List Char → Bool
  | [] => true
  | '+' :: identifiers => (splitBy (· == '.') identifiers).all isBuildIdentifier
  | _ => false

/-- Gives the version core of a version, its characters before the first hyphen-minus or plus
sign.

{cite "prestonwerner2013semantic"}[2] -/
def versionCoreOf (version : List Char) : List Char :=
  version.takeWhile fun character ↦ character != '-' && character != '+'

/-- Gives the pre-release of a version, its characters from the first hyphen-minus after the
version core to the first plus sign, which are absent where the version has no pre-release.

{cite "prestonwerner2013semantic"}[9] -/
def preReleaseOf (version : List Char) : List Char :=
  (version.dropWhile fun character ↦ character != '-' && character != '+').takeWhile
    fun character ↦ character != '+'

/-- Gives the build metadata of a version, its characters from the first plus sign, which are
absent where the version has no build metadata.

{cite "prestonwerner2013semantic"}[10] -/
def buildMetadataOf (version : List Char) : List Char :=
  version.dropWhile fun character ↦ character != '+'

/-- Tells whether a text is a version that Semantic Versioning 2.0.0 calls valid, a version core
followed by an optional pre-release and optional build metadata.

{cite "prestonwerner2013semantic"}[Backus–Naur Form Grammar for Valid SemVer Versions] -/
def isVersion (version : String) : Bool :=
  isVersionCore (versionCoreOf version.toList) && isPreRelease (preReleaseOf version.toList) &&
    isBuildMetadata (buildMetadataOf version.toList)

/-- A text $`v` is a version exactly when its version core, its pre-release, and its build metadata
each take their form, $`\mathrm{isVersion}(v) \iff \mathrm{isVersionCore}(c) \land
\mathrm{isPreRelease}(r) \land \mathrm{isBuildMetadata}(b)`. -/
theorem isVersion_iff (version : String) :
    isVersion version = true ↔
      isVersionCore (versionCoreOf version.toList) = true ∧
        isPreRelease (preReleaseOf version.toList) = true ∧
          isBuildMetadata (buildMetadataOf version.toList) = true := by
  simp only [isVersion, Bool.and_eq_true, and_assoc]

/-- A numeric identifier of two or more digits starts with no zero, so no number of a version
carries a leading zero.

{cite "prestonwerner2013semantic"}[2] -/
theorem isNumericIdentifier_zero_cons (second : Char) (rest : List Char) :
    isNumericIdentifier ('0' :: second :: rest) = false := by
  simp [isNumericIdentifier]

end Falkara.Copyedit
