# CredoContrib [![Hex][hex-badge]][hex]

CredoContrib is a set of additional checks for the [Credo static analysis tool][credo].
Many of the checks are implementations of rules from
[christopheradams/elixir_style_guide][styleguide]. Contributions welcome!

[credo]: https://github.com/rrrene/credo
[hex-badge]: https://img.shields.io/hexpm/v/credo_contrib.svg
[hex]: https://hex.pm/packages/credo_contrib
[styleguide]: https://github.com/christopheradams/elixir_style_guide

## Installation

Add `credo_contrib` to the list of dependencies in your `mix.exs`:

```elixir
def deps do
  [
    {:credo_contrib, "~> 0.4.0", only: [:dev, :test], runtime: false}
  ]
end
```

## Usage

Add `CredoContrib` as a plugin in your `.credo.exs` to enable all checks:

```elixir
%{
  configs: [
    %{
      name: "default",
      plugins: [
        {CredoContrib, []}
      ]
    }
  ]
}
```

Or add the desired checks individually:

```elixir
%{
  configs: [
    %{
      name: "default",
      checks: [
        {CredoContrib.Check.FunctionBlockSyntax, allow_single_kw_defs: false},
        # …
      ]
    }
  ]
}
```

## Available Checks

#### `CredoContrib.Check.CallbackOrder`

Requires callbacks in GenServer, LiveView, and Mob screen modules to appear in a conventional
order (e.g. `start_link`, `init`, `handle_continue`, public API, then `handle_*` in a GenServer)

#### Options

* `genserver_modules` (default: `[GenServer]`): Modules whose `use` marks a GenServer
* `live_view_modules` (default: `[Phoenix.LiveView]`): Modules whose `use` marks a LiveView
  (`use SomeWeb, :*live_view` is also detected)
* `screen_modules` (default: `[Mob.Screen]`): Modules whose `use` marks a Mob screen

---

#### `CredoContrib.Check.CaseNilFallback`

Disallows a `case` with an unused pattern match and a `_ -> nil` catch-all in favor of
`if match?(pattern, expr)`

```elixir
## GOOD

if match?({:allow, _}, authorize(user, action)) do
  run(action)
end

## BAD

case authorize(user, action) do
  {:allow, _} -> run(action)
  _ -> nil
end
```

---

#### `CredoContrib.Check.CaseOnNilBinding`

Disallows a `case` that only distinguishes `nil` from a bound value in favor of `if` with a match

```elixir
## GOOD

if id = Map.get(params, "id") do
  load(id)
else
  :none
end

## BAD

case Map.get(params, "id") do
  nil -> :none
  id -> load(id)
end
```

---

#### `CredoContrib.Check.DocWhitespace`

Disallows extraneous whitespace in documentation strings:

```elixir
## GOOD

defmodule Foo do
  @moduledoc """
  This is a module
  """

  @doc """
  This is a function
  """
  def bar do
    :ok
  end
end

## BAD

defmodule Foo do
  @moduledoc """

  This is a module

  """

  @doc """

  This is a function

  """
  def bar do
    :ok
  end
end
```

---

#### `CredoContrib.Check.EctoKeywordWhere`

Prefers the keyword-list form of Ecto `where`/`having` over explicit-binding equality checks

```elixir
## GOOD

User
|> where(account_id: ^account_id)

## BAD

User
|> where([u], u.account_id == ^account_id)
```

---

#### `CredoContrib.Check.EctoPinnedLiteral`

Disallows pinning literal values with `^` in Ecto queries, where they can be used directly

```elixir
## GOOD

User
|> where(role: :admin)
|> where([u], u.age > 18)

## BAD

User
|> where(role: ^:admin)
|> where([u], u.age > ^18)
```

---

#### `CredoContrib.Check.EmptyDocString`

Disallows `@doc` strings that do not contain any text.

```elixir
## GOOD

@doc """
This is a function
"""
def bar do
  :ok
end

## BAD

@doc """
"""
def bar do
  :ok
end
```

---

#### `CredoContrib.Check.FunctionBlockSyntax`

Disallows mixing of `def …, do:` syntax with multiple `def … do … end`-style
definitions

https://github.com/christopheradams/elixir_style_guide#multiple-function-defs

#### Options

* `allow_single_kw_defs` (default: `true`): Set to `false` to only allow `def …, do:` syntax for
  functions with multiple heads

---

#### `CredoContrib.Check.FunctionNameUnderscorePrefix`

Disallows function names prefixed with a single underscore

https://github.com/christopheradams/elixir_style_guide#private-functions-with-same-name-as-public

---

#### `CredoContrib.Check.ModuleAlias`

Disallows `alias __MODULE__` and `@foo __MODULE__`

https://github.com/christopheradams/elixir_style_guide#module-pseudo-variable

---

#### `CredoContrib.Check.MultilineCallbackReturn`

Disallows wrapping a multi-line expression inside a callback's return tuple

```elixir
## GOOD

def handle_event("save", params, socket) do
  socket = assign(socket, form: to_form(params), saved?: true)
  {:noreply, socket}
end

## BAD

def handle_event("save", params, socket) do
  {:noreply,
   assign(socket,
     form: to_form(params),
     saved?: true
   )}
end
```

#### Options

* `callbacks`: Names of the callback functions whose returns are checked (default: common
  GenServer, LiveView, and LiveComponent callbacks)
* `tags` (default: `[:cont, :halt, :noreply, :ok, :reply, :stop]`): Leading atoms of the return
  tuples that are checked

---

#### `CredoContrib.Check.MultilineCaseSubject`

Disallows a multi-line expression between `case` and `do`

```elixir
## GOOD

user = Repo.get_by(User, email: email, confirmed: true)

case user do
  …
end

## BAD

case Repo.get_by(User,
       email: email,
       confirmed: true
     ) do
  …
end
```

---

#### `CredoContrib.Check.MultilineKeywordBlock`

Disallows `if`/`unless` keyword forms that span several lines and function definitions that start
a line with `do:`

```elixir
## GOOD

if valid? do
  save(changeset)
else
  {:error, changeset}
end

## BAD

if valid?,
  do: save(changeset),
  else: {:error, changeset}

def name(%{first: first, last: last}),
  do: "#{first} #{last}"
```

---

#### `CredoContrib.Check.PublicPrivateFunctionName`

Disallows public and private functions with the same name

https://github.com/christopheradams/elixir_style_guide#private-functions-with-same-name-as-public

---

#### `CredoContrib.Check.SingleClauseKeywordDef`

Disallows `def …, do:` syntax for single-clause functions

```elixir
## GOOD

def start_link(opts) do
  GenServer.start_link(__MODULE__, opts)
end

def empty?([]), do: true
def empty?(_list), do: false

## BAD

def start_link(opts), do: GenServer.start_link(__MODULE__, opts)
```

---

#### `CredoContrib.Check.UnsortedCallbackClauses`

Requires clauses of message-handling callbacks to be sorted by the leading literal of the message
they match. A clause without such a literal (e.g. a catch-all) splits the clauses into separately
sorted groups.

```elixir
## GOOD

def handle_event("delete", params, socket), do: …
def handle_event("save", params, socket), do: …

## BAD

def handle_event("save", params, socket), do: …
def handle_event("delete", params, socket), do: …
```

#### Options

* `functions` (default: `[:handle_call, :handle_event, :handle_info]`): Callbacks whose clauses
  must be sorted

---

#### `CredoContrib.Check.WithBareVariableMatch`

Disallows a bare variable on the left of `<-` in `with`, which always matches

```elixir
## GOOD

with {:ok, user} <- fetch_user(id),
     name = display_name(user) do
  …
end

## BAD

with {:ok, user} <- fetch_user(id),
     name <- display_name(user) do
  …
end
```

## Removed Checks

These checks have been removed in favor of checks provided by Credo or other Credo check libraries:

* `CredoContrib.Check.EmptyTestBlock`: use [`Jump.CredoChecks.TestHasNoAssertions`][test-has-no-assertions]
* `CredoContrib.Check.ModuleDirectivesOrder`: use [`Credo.Check.Readability.StrictModuleLayout`][strict-module-layout]
* `CredoContrib.Check.SingleFunctionPipe`: use [`Credo.Check.Readability.SinglePipe`][single-pipe]

[test-has-no-assertions]: https://hexdocs.pm/jump_credo_checks/Jump.CredoChecks.TestHasNoAssertions.html
[strict-module-layout]: https://hexdocs.pm/credo/Credo.Check.Readability.StrictModuleLayout.html
[single-pipe]: https://hexdocs.pm/credo/Credo.Check.Readability.SinglePipe.html

## Development

```sh
nix develop -c mix deps.get
nix develop -c mix ci
```

## License

[ISC](LICENSE.md)
