# Agent skills for CoordinationStack

These folders are [Agent Skills](https://agentskills.io): instructions that teach a coding agent (Claude Code,
Codex, Cursor and others that support the format) how to use CoordinationStack in your app.

| Skill | What it helps with |
|---|---|
| [`coordinationstack-migrate`](coordinationstack-migrate/SKILL.md) | Moving an app from `NavigationStack`, `NavigationLink`, `navigationDestination`, `.sheet(isPresented:)` and `.fullScreenCover` to CoordinationStack, screen by screen. |
| [`coordinationstack-direct-proxies`](coordinationstack-direct-proxies/SKILL.md) | `push`, `pop`, `sheet`, `fullScreenSheet`, `popup` and `dismissRoot` from the environment, multi-step flows in sheets, and popups with `PopupContentPresenter`. |
| [`coordinationstack-global-navigation`](coordinationstack-global-navigation/SKILL.md) | Global destinations with `navigate.global(destination:style:)`, component events with `navigate.after(event:)`, and where to attach their handlers. |

The agent loads a skill on its own when your request matches it, for example "migrate this screen to
CoordinationStack" or "open the tag screen from this row".

## Install

### With the `skills` CLI

```bash
npx skills add OlehKorchytskyi/CoordinationStack
```

Add `--skill coordinationstack-migrate` (or another name) to install one skill only. The CLI asks which agents to
install for.

### By hand

Copy the skill folders into the folder your agent reads skills from:

| Agent | Project folder | All projects |
|---|---|---|
| Claude Code | `.claude/skills/` | `~/.claude/skills/` |
| Codex, Cursor and other agents | `.agents/skills/` | see your agent's docs |

For example, from your app's repository:

```bash
git clone --depth 1 https://github.com/OlehKorchytskyi/CoordinationStack /tmp/CoordinationStack
mkdir -p .claude/skills
cp -R /tmp/CoordinationStack/skills/coordinationstack-* .claude/skills/
```

Copy the whole folder of each skill: `SKILL.md` links to files in its `references/` folder.

## Updating

The skills follow the library's public API. When you update the package, update the skills too: run
`npx skills add` again or copy the folders again.
