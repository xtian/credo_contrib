# Changelog

## Unreleased

* Add Check.EctoPinnedLiteral

## 0.3.0

* Require credo ~> 1.7 and Elixir ~> 1.18
* Add Check.CallbackOrder
* Add Check.CaseNilFallback
* Add Check.CaseOnNilBinding
* Add Check.EctoKeywordWhere
* Add Check.MultilineCallbackReturn
* Add Check.MultilineCaseSubject
* Add Check.MultilineKeywordBlock
* Add Check.SingleClauseKeywordDef
* Add Check.UnsortedCallbackClauses
* Add Check.WithBareVariableMatch
* Remove Check.EmptyTestBlock in favor of `Jump.CredoChecks.TestHasNoAssertions`
* Remove Check.ModuleDirectivesOrder in favor of `Credo.Check.Readability.StrictModuleLayout`
* Remove Check.SingleFunctionPipe in favor of `Credo.Check.Readability.SinglePipe`

## 0.2.0

* Add `CredoContrib` plugin which adds all checks from this package to your configuration
* Add Check.EmptyDocString
* Add Check.EmptyTestBlock
* Add Check.FunctionNameUnderscorePrefix
* Check.DocWhitespace: Disallow docstrings that contain only whitespace

## 0.1.1

* Make compatible with credo 1.x

## 0.1.0

* Check.ModuleFilePath: Mark as unstable

## 0.1.0-rc3

* Check.ModuleFilePath: Handle modules in web/

## 0.1.0-rc2

* Check.ModuleFilePath: Handle top level module as lib directory (#5)
* Check.SingleFunctionPipe: Document ignored_locals option (#4)
* Add Check.PublicPrivateFunctionName (#1)

## 0.1.0-rc1

* Initial release
