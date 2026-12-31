# 10. THE STORY, MADE CLEAR (old PM, 31 Dec 04:30)
Jamie, 31 Dec 04:22: "Story line not clear, give this some deep thought." He is right, and the writing is not the fault: `docs/DESIGN.md` has a good story and `Story/Dialogue.luau` has 36 scenes. **The fault is that the story is only ever TALKED AT the player, in lines he can skip, and nothing on screen says what he is trying to do or how far he has got.**

## The story in three sentences (every chat learns this by heart)
Fifteen years ago every wandmaker in Crookwick vanished in one night. You are the first to open since, and a kind Inspector pays you to get better and to bring him one core from each of seven legends. He is the one who did it, the seven cores finish what he started, and the old man who bought your first twig is the only one who can help you stop him.

## Five things that make it clear, in order of worth
1. **ONE GOAL THE PLAYER CAN SEE: seven cores.** Each night boss gives one core. Hollow carries a case with seven empty hollows in it (Day already built a wand case: same craft). At each evening he opens it: you see what is in it and what is missing. Top of the journal, always: "Cores for the Inspector: 2 of 7". This ties the day (earn, grow the shop), the night (bosses) and the plot (why he pays you) into one line a ten-year-old can follow. As the clues mount the same counter turns from a to-do list into a dread: by five of seven the player should not want to fill it.
2. **THE MYSTERY IS A PLACE, NOT A SPEECH: thirteen dead shops.** Lantern Lane has them already. Each gets a name board of a vanished maker and one thing left behind in the window (a half-carved wand, a cold kettle, a child's shoe). Every chapter one of them gives up something you can pick up. The player walks past the question every single day.
3. **"WHAT WE KNOW": one page of the journal, one new line per chapter, with a thing you can look at.** Ch1 "Nobody has made a wand here in fifteen years." Ch2 "A wand we sold was used on the bridge. Somebody is buying them back." Ch3 "The boarded shop was Ambrose's." Ch4 "The Guild's list of cores is in the Inspector's hand." Ch5 "There is no Guild. The papers and the certificates have one signature." Ch6 "He needs the seventh. He is coming for it himself." Anybody who skipped every word can read six lines and know the story. Loading a save shows this page first ("So far").
4. **EVERY CHAPTER HAS A CARD IN AND A HOOK OUT.** In: five seconds, the chapter's name and one line ("Chapter 2. The Cart. Something you made comes back."). Out: one thing SEEN, not said, that makes you want tomorrow (Ch1: Ambrose, alone, holding your twig like it is glass. Ch3: Hollow's shadow stops outside Ambrose's old door and goes on). No scene over three lines unless the player chooses to ask.
5. **THE BOSSES BELONG TO THE STORY.** Each legend went wrong BECAUSE the wandmakers went: nobody has tended the oak, sung to the bell, fed the troll in fifteen years. Tansy says one line of that when she gives the job. Each ends in a choice, kind or cruel, shown plainly, and the journal says who will remember it. At the finale the ones you were kind to walk in through the door. That pay-off only works if the player saw the choice at the time.

## The hidden signature (keep, but help it)
Hollow's hooked V on the certificate is the clue for sharp players. Now that he stamps the board by hand (Day's stamp), let the player SEE him sign, every evening, the same hooked V. Then the forged order in chapter 2 carries it small in a corner. Nobody is told. In chapter 5 the "What we know" page lays the two side by side.

## Who does what
- **Day** (owns the run of play): 1 (the case and the counter), 4 (cards and hooks), and the order things happen in. First: the seven-hollow case at the evening, and the line on the journal.
- **Hands and interface** (owns the journal and panels): 3 (the page, "So far" on loading), the counter's look.
- **Characters** (owns what people say and do): cut every scene to three lines, play the hooks (they are acting, not talk), Hollow signing.
- **Nights** (owns the bosses): 5, and the finesse list in `talk/NOW.md`.
- **Ground and town** (owns the lane; silent): 2. Until it wakes, **Day** places the name boards and window things with what exists.
Nothing here needs new art beyond small props. It needs the story put where the player's eyes already are.
