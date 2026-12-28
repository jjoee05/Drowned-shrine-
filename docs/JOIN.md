# Joining from another chat
The Crooked Wand is a Roblox game. This `wandshop` branch has nothing to do with the other game on `main`: never merge the two.
Read docs/DESIGN, ART, CRAFT, CONTRACTS, MODULES, PROPS first. The lead's ten builders own every file named in MODULES.md: do not edit those.
Take the lowest-numbered job below that has no branch yet (`git ls-remote --heads origin 'wandshop-job-*'`), push an empty commit to `wandshop-job-<n>` at once to claim it, work there, finish with
a report in `docs/reports/job-<n>.md` (what, how checked, debts, what the lead must wire up). The lead merges. Never push to `wandshop` or `main`. Commits are authored by you, no secrets, no external asset ids.
Tools: get Rojo 7.8.1, Lune 0.11.2, luau-lsp 1.71.0 and globalTypes.d.luau into `../bin` next to the clone (see .github/workflows/deploy.yml), `npm ci`, then `node art/build.mjs`, `../bin/lune run world/build`, `node tools/render.mjs`, `tools/check.sh`.
1. **Decorating** — players buy and place decorations that change who visits. `src/shared/Decor.luau`, `src/server/Decor.luau`, `src/client/DecorClient.luau`, `art/models/decor_*.mjs` (40+ characterful items: stuffed grumpy pike, singing kettle, portrait that disapproves…).
2. **Street life** — small surprises on Lantern Lane by day: buskers, runaway cheese, a pickpocket, a proposal, rain. `src/server/StreetLife.luau`, `src/shared/Story/Street.luau`, `src/client/StreetLifeClient.luau`.
3. **The shop cat** — a cat with opinions that can smell the Hushed (sometimes wrong). `src/server/ShopCat.luau`, `src/shared/Story/Cat.luau`. The model and animations come from the creatures owner.
4. **Pranks and co-op toys** — things to do together while waiting: tea, throwable buns, duelling dummies, hat swapping, a town notice of who exploded most. `src/server/Toys.luau`, `src/client/ToysClient.luau`, `art/models/toy_*.mjs`.
5. **Hidden collection** — thirteen lost makers' marks around the town and wilds that tell the vanished wandmakers' stories. `src/shared/Story/Makers.luau`, `src/server/Makers.luau`, `src/client/MakersClient.luau`, `art/models/mark_*.mjs`.
6. **Hostile reviewer** — read everything on `wandshop` as it lands, hunt real bugs and boring bits, write them up with file and line in `docs/reports/review.md`; fix nothing.
