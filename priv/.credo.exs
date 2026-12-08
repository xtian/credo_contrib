%{
  configs: [
    %{
      name: "default",
      checks: [
        {CredoContrib.Check.CallbackOrder},
        {CredoContrib.Check.DocWhitespace},
        {CredoContrib.Check.EmptyDocString},
        {CredoContrib.Check.FunctionBlockSyntax},
        {CredoContrib.Check.FunctionNameUnderscorePrefix},
        {CredoContrib.Check.ModuleAlias},
        {CredoContrib.Check.PublicPrivateFunctionName}
      ]
    }
  ]
}
