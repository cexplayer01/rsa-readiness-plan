# The pretty-URL defect: what a Netlify → nginx migration quietly breaks

Found while implementing this plan on an eight-site estate that had been
migrated from Netlify to self-hosted nginx (Next.js static exports).

## Symptom (two shapes, one root cause)

- On sites whose nginx used `try_files $uri $uri.html $uri/ =404;`:
  page URLs **with a trailing slash** returned **403**. The page's payload
  directory (`/pricing/` holding the route's data files) shadows the page
  file (`pricing.html`) — the `$uri/` candidate matches the directory,
  nginx's index module finds no `index.html` in it, and the request dies
  as 403.
- On sites whose nginx used `try_files $uri $uri/ =404;` (no `.html`
  candidate at all): **every file-based page 404'd on direct visit**,
  slashed or not. Those pages were reachable only by client-side
  navigation from the homepage — shared links, refreshes, and crawlers
  all hit 404s.

Netlify serves `<name>.html` at both `/name` and `/name/` natively.
Neither nginx pattern above reproduces that, and both failure shapes are
invisible if you only ever test the homepage and click around.

## Root cause

The migration's nginx templates never implemented pretty-URL semantics:
no candidate in `try_files` maps a slashed URL to its page file, and on
half the estate the page-file candidate was missing entirely.

## The fix

Compute the page-file candidate for slashed URLs in an `http`-context
`map`, and put it first in `try_files` on every affected location:

```nginx
map $uri $page_html {
    ~^/(?<p>.+)/$  /$p.html;
    default        /.no-page-html;
}

# in each server block / location:
try_files $page_html $uri $uri.html $uri/ =404;
```

Before applying, run the **collision check**: a directory that contains
an `index.html` *and* has a sibling `<name>.html` file would change
behavior (the file wins at the slashed URL). Enumerate both sets per
site; where a collision is intentional (a hand-built redirect), it is
usually already expressed as an exact-match `location` — which takes
precedence and is unaffected.

## Two operational lessons that cost real time

1. **Single-file bind mounts pin inodes.** Replacing a container-mounted
   config with `mv` swaps the inode; the container keeps reading the old
   file and your reload silently does nothing. Edit mounted configs
   **in place** (same inode — verify with `stat` before/after), or
   restart the container.
2. **Verify at the layer where behavior lives.** A green `nginx -t` and
   a successful reload prove nothing about routing. Census the surface:
   every page, every depth, both URL forms
   ([route-census.sh](route-census.sh)). On this estate the full census
   was 2,326 probes; the top-level-only version of it had signed off on
   four sites whose interior pages were 404ing.
