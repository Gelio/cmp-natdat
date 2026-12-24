# cmp-natdat

A [nvim-cmp](https://github.com/hrsh7th/nvim-cmp) source for turning natural
dates into ISO dates. It also works with
[blink.cmp](https://github.com/Saghen/blink.cmp) through
[blink.compat](https://github.com/Saghen/blink.compat).

## Demo

https://github.com/Gelio/cmp-natdat/assets/889383/1d6d388d-2a10-4923-9156-b99764c5a342

## Examples

- `@now` -> `2023-10-13 12:38`
- `@tomorrow` -> `2023-10-14`
- `@tomorrow 725` -> `2023-10-14 7:25`
- `@last Friday 2pm` -> `2023-10-06 14:00`
- `@Oct 8 2021` -> `2021-10-08`
- `@today 14:20` -> `2023-10-13 14:20`
- `@7:25` -> `2023-10-13 7:25`

## Features

- autocomplete for partially typed month names, relative dates
- supported formats:
  - `now`
  - `yesterday`, `today`, `tomorrow` with optional time
  - days of week (Monday -> Sunday), with optional `last`/`next` modifier and
    time
  - full dates: month, day, optional year, optional time
  - time: am/pm, or 24h format. Without a date, it uses the current date

## Setup

cmp-natdat is tested with Neovim 0.10.4, the latest stable version, and nightly.

### nvim-cmp

1. Install the plugin

   Using [lazy.nvim](https://github.com/folke/lazy.nvim):

   ```lua
   { "Gelio/cmp-natdat", config = true }
   ```

   `config = true` is necessary so lazy.nvim calls
   `require("cmp_natdat").setup()` to register the source.

   With other plugin managers, call `require("cmp_natdat").setup()` yourself
   after the plugin is loaded.

2. Add the source to the list in your nvim-cmp configuration

   ```lua
   sources = {
       { name = "natdat" },
       --- other sources...
   }
   ```

### blink.cmp

Using [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
    "saghen/blink.cmp",
    version = "1.*",
    dependencies = {
        { "saghen/blink.compat", version = "*", lazy = true, opts = {} },
        {
            "Gelio/cmp-natdat",
            opts = {
                cmp_kind_text = "NatDat",
                highlight_group = "BlinkCmpKindText",
            },
        },
    },
    opts = {
        sources = {
            default = { "lsp", "path", "snippets", "buffer", "natdat" },
            providers = {
                natdat = {
                    name = "natdat",
                    module = "blink.compat.source",
                },
            },
        },
    },
}
```

## Configuration (optional)

`cmp-natdat` accepts the following optional configuration, passed as a table to
the `setup()` method:

- `cmp_kind_text` - the text to use as the completion item's label in the
  completions popup.

  Default: `Text` in nvim-cmp. blink.cmp uses its own label unless this option
  is set.

- `highlight_group` - the name of an existing highlight group to use for that
  completion item's label in the completions popup.

  Default: `CmpItemKindText` in nvim-cmp. blink.cmp uses its own highlight group
  unless this option is set.

Example:

```lua
{
    "Gelio/cmp-natdat",
    opts = {
        cmp_kind_text = "NatDat",
        highlight_group = "Red",
    },
}
```

![cmp-natdat completions in the nvim-cmp popup are labeled "NatDat" in red](https://github.com/Gelio/cmp-natdat/assets/889383/52730df8-e355-4f4e-842f-d4cb283fbb12)

### Calendar icon

To get the most out of the custom cmp kind text, you can also use
[lspkind.nvim](https://github.com/onsails/lspkind.nvim) to show the calendar
icon (📅) for cmp-natdat completions:

```lua
require("lspkind").init({
    symbol_map = {
        NatDat = "📅",
    },
})
```

![cmp-natdat completions use the calendar icon](https://github.com/Gelio/cmp-natdat/assets/889383/9bf4df4c-fdfb-44d7-a60f-2a8370c94935)

In blink.cmp, set the icon for the kind text in the blink.cmp options instead:

```lua
appearance = {
    kind_icons = {
        NatDat = "📅",
    },
},
```

## WARNING: cool tech inside

Parsing the dates is done using [pcomb](./lua/pcomb/), a Lua parser combinator
library. Its API is inspired by Rust's [nom](https://github.com/rust-bakery/nom)
crate.

`pcomb` can also be used in other plugins to parse other text input into a more
structured format. It is flexible and makes it easy to build parsers from the
bottom-up:

```lua
---@type pcomb.Parser<{ [1]: integer, [2]: pcomb.NIL | integer }>
local day_of_month_and_opt_year = psequence.sequence({
    -- Day of month
    pcharacter.integer,
    pcombinator.opt(psequence.preceded(
        pcharacter.multispace1,
        -- Year
        pcharacter.integer,
    ))
})
```

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md).
