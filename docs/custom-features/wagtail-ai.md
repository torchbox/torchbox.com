# Wagtail AI

AI-assisted content editing in the Wagtail admin, powered by [wagtail-ai](https://wagtail-ai.readthedocs.io/latest/).

## Configuration

Installed in every environment, following the [installation guide](https://wagtail-ai.readthedocs.io/latest/installation/). The provider SDKs aren't imported at startup. They load the first time an AI feature is used.

| Variable                 | Required             | Default      | Description                                                             |
| ------------------------ | -------------------- | ------------ | ----------------------------------------------------------------------- |
| `OPENAI_API_KEY`         | Yes                  | —            | OpenAI key. Always needed, because the rich text AI button uses OpenAI  |
| `WAGTAIL_AI_MODEL_ID`    | No                   | `gpt-6-luna` | Model for the rich text AI button, as known to the `llm` package        |
| `WAGTAIL_AI_TOKEN_LIMIT` | No                   | `8192`       | Token limit for `WAGTAIL_AI_MODEL_ID`, used to split long text          |
| `WAGTAIL_AI_PROVIDER`    | No                   | `openai`     | [any-llm](https://docs.mozilla.ai/any-llm/) provider for agent features |
| `WAGTAIL_AI_MODEL`       | No                   | `gpt-6-luna` | Model for agent features, for the chosen provider                       |
| `ANTHROPIC_API_KEY`      | When using Anthropic | —            | Anthropic key, if `WAGTAIL_AI_PROVIDER=anthropic`                       |

wagtail-ai has two separate configs, and `base.py` sets both:

- **`BACKENDS`**, used by the rich text AI button, goes through the [`llm`](https://llm.datasette.io/) package. Only OpenAI models are installed for it.
- **`PROVIDERS`**, used by agent features such as content feedback, goes through any-llm and can use any supported provider.

## Where editors see it

- **AI button (wand icon) in the rich text toolbar**, on fields that use the default editor (no `features` argument), such as a Showcase block paragraph's **Summary**.
- **Content feedback** in the page editor's **Checks** side panel.
- **AI agent settings** in the **Settings** menu, and the button's prompts in their own admin menu item.

AI title and description panels and image description aren't set up in this project.

## Local development

Add your OpenAI key to a `.env` file in the project root (see `.env.example`):

```
OPENAI_API_KEY=sk-...
```

The `web` service loads `.env` when its container is created, so run `fab restart` after a change. Its `docker compose up` recreates the container when `.env` has changed. A plain `docker compose restart` doesn't reload it.

Without a key, the AI features still show in the admin but fail when used.

On Wagtail 8 the rich text toolbar only appears while the cursor is in the field.

## Notes for developers

- **App order.** `wagtail_ai` must come before `wagtail.admin` in `INSTALLED_APPS`. It overrides Wagtail admin templates, including the Checks side panel, and loses them silently otherwise.
- **Rich text features.** The project defines its own `DEFAULT_RICH_TEXT_FEATURES`, so `base.py` appends `"ai"` to it. Fields using `NO_HEADING_RICH_TEXT_FEATURES` or `PARAGRAPH_RICH_TEXT_FEATURES` don't get the button. Add `"ai"` to those lists to offer it there.
- **Memory.** The provider SDK loads the first time an AI feature is used, not at startup, and stays in that worker's memory afterwards.

## Troubleshooting

A failed AI button shows `POST /admin/ai/text_completion/ 500` in the browser console, often followed by `Minified React error #200`, which can be ignored. The real error is in the runserver console:

- **`KeyError: 'BACKENDS'`:** `WAGTAIL_AI` has no `BACKENDS`, usually because `local.py` overrides `WAGTAIL_AI` with only `PROVIDERS`.
- **`openai.AuthenticationError` (401):** the OpenAI key is missing or wrong. If it's in `.env`, check the container was recreated after you added it.
- **`NoTokenLimitFound`:** a custom `BACKENDS` config has no `TOKEN_LIMIT` for a model wagtail-ai doesn't know.
