# Playing online

## How to play together
**Through Steam (friends anywhere).** Everybody has Steam running and the same build of the game.
1. One person: *Online → Open a table on Steam*. In Steam this shows as playing "Spacewar"; that is Valve's test game, which
   this game borrows its connection from.
2. The others: *Online*, and pick the friend from *Friends at a table now*. Or the host presses *Invite friends*. "Join game" in the
   Steam friends list also works while the game is open. (With the game closed, Steam would start the real Spacewar.)
3. Every PC may bring one to four people: press A on another pad to sit down. The host sets the rules and the bots and starts, once everybody has picked a fighter and is ready. After a match everybody gets ready anew; AGAIN starts a rematch without asking.

Only friends of the host can join. No ports need opening: everything runs over Valve's relays, so nobody sees anybody's address.

**On the same network.** *Open a table on this network*; the bottom of the screen shows the address the others type under *Join by address*.
Windows asks once whether the game may use the network: allow private networks. Over the internet this way needs UDP port 24570
forwarded, so use Steam instead.

**If somebody joins during a match** they wait at the door and get in when it ends. **If somebody leaves**, a bot takes over their
fighter. **If the host leaves**, everybody is back in the menu with a message.

## How it works
| Where | What |
|---|---|
| `src/net/net.gd` (autoload `Net`) | The table of eight seats, the connection, starting and ending matches. Offline is the same code with nobody else there |
| `src/net/steam_link.gd` | Everything Steam: lobbies, invites, friends at a table. Without Steam it switches itself off (`on`, `why`) |
| `src/ui/menus.gd` | Loads the match on every machine, countdown, results. The Arena is always `/root/Main/Arena` |
| `src/arena/arena.gd` | Messages during a match |

- **At the door** (`Net._auth`): a machine says which game and build it is before it counts as connected. Another build, another game or a
  full table is refused with a sentence that says why. The build is `config/version`, the release's build number and `Net.PROTOCOL`; raise
  `PROTOCOL` when a message changes.
- **Lobbies** are friends-only and carry `game`, `version`, `state` and `people`, so other people's Spacewar lobbies never show up.
- **The table** belongs to the host. Others ask (`Net._ask`), the host checks that the seat is theirs and sends the table to everybody.
- **A match**: the host settles random picks and sends seats and rules; every machine loads and says so; when all have (or after 90 s
  without the ones that haven't) the countdown runs, and the host calls `arena.begin`.
- **In the match** every person's machine moves its own fighters and decides what they hit; the host moves the bots and decides health,
  knockouts, scores, drinks and time. Positions go out 30 times a second, 29 bytes per fighter. Each carries a count of hits and respawns so far, so
  news from before the last hit can't undo it.
- **What clients send is checked** in `arena.gd`: only for their own fighters (`_from`), only known fields with sane numbers (`_clean_hit`).

## Checks
```bash
tools/check/net.sh plain|bad|leave|hostgone|late|build|child|rude   # two or three real copies on this PC, bots as players; prints what differs
tools/check/steam.sh                                          # Steam starts as app 480 and a lobby opens, then closes again
tools/check/menus.sh <outdir>                                 # pictures of every menu; --views=2,3,4 for split screen with frame rates
```
Joining through Steam needs two accounts on two PCs, so no script can check it.
