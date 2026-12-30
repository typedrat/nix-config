## Web tools

The built-in WebSearch and WebFetch are disabled, and so is the `web-fetch`
subagent. Choose the replacement by task:

- **A question with a factual answer:** Parallel `web_search`. Its excerpts
  usually answer the question without a fetch.
- **Pages, papers, posts or people matching a description:** Exa
  `web_search_exa`.
- **A known URL:** Parallel `web_fetch`, with an objective for the relevant
  parts or `full_content` for the whole page. Exa `web_fetch_exa` takes many
  URLs at once.
- **Exact wording, a PDF, or a localhost or private URL:** run
  `fetch-doc <url> > <file>.md` in Bash, writing to a scratch directory, then
  read the file. The coverage line on stderr says whether text was dropped;
  `--raw` includes navigation and footers. It does not run JavaScript.
- **A page that needs JavaScript or clicking:** the `browser` subagent, or
  `agent-browser` from Bash for a few quick steps. Neither exists on hosts
  without Chrome.

Parallel and Exa see every query and URL. Never send them tokens, private
links or private text.
