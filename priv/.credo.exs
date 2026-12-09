%{
  configs: [
    %{
      name: "default",
      checks: [
        {CredoContrib.Check.CallbackOrder},
        {CredoContrib.Check.CaseNilFallback},
        {CredoContrib.Check.CaseOnNilBinding},
        {CredoContrib.Check.DocWhitespace},
        {CredoContrib.Check.EctoKeywordWhere},
        {CredoContrib.Check.EctoPinnedLiteral},
        {CredoContrib.Check.EmptyDocString},
        {CredoContrib.Check.FunctionBlockSyntax},
        {CredoContrib.Check.FunctionNameUnderscorePrefix},
        {CredoContrib.Check.ModuleAlias},
        {CredoContrib.Check.MultilineCallbackReturn},
        {CredoContrib.Check.MultilineCaseSubject},
        {CredoContrib.Check.MultilineKeywordBlock},
        {CredoContrib.Check.PublicPrivateFunctionName},
        {CredoContrib.Check.SingleClauseKeywordDef},
        {CredoContrib.Check.UnsortedCallbackClauses},
        {CredoContrib.Check.WithBareVariableMatch}
      ]
    }
  ]
}
