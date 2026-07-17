# 🌱 Getting Started with GrayWire

New to the command line? New to cybersecurity? **Perfect — this is exactly who GrayWire is for.** This page gets you from zero to your first level.

---

## 1. What you need

- A computer that can run **SSH** (an "SSH client").
  - **Linux / macOS:** already installed. Open your Terminal.
  - **Windows:** open **PowerShell** (built-in) or **Windows Terminal** — `ssh` is included.
- Access to a running **GrayWire server**. Either:
  - Your instructor gives you a host + port, **or**
  - You run it yourself with Docker (see [instructor-guide.md](instructor-guide.md)).

That's it. You don't install any hacking tools on your laptop — every tool you need is already inside the game.

---

## 2. What is SSH?

**SSH** ("Secure Shell") is how you remotely log into another computer's command line over the network. You'll type something like:

```bash
ssh graywire0@localhost -p 2222
```

Breaking that down:

| Piece | Meaning |
|-------|---------|
| `ssh` | the program that connects you |
| `graywire0` | **who** you're logging in as (the level) |
| `@localhost` | **which machine** (`localhost` = this computer; or an IP your instructor gives you) |
| `-p 2222` | **which port** the SSH service listens on (GrayWire's Linux track uses `2222`) |

It will ask for a **password**. For level 0 the password is literally `graywire0`.

> 💡 When you type a password in a terminal, **nothing appears** — no dots, no stars. That's normal. Type it and press Enter.

The first time you connect it asks *"Are you sure you want to continue connecting?"* — type `yes`.

---

## 3. The game loop

Every level works the same way:

```
┌─────────────────────────────────────────────────────────────┐
│ 1. Log in as graywireN                                       │
│ 2. Read your mission:   cat level-goal                       │
│ 3. Use the skill it teaches to uncover the NEXT password     │
│ 4. Log in as graywire(N+1) with that password                │
│ 5. Repeat until you win 🏁                                    │
└─────────────────────────────────────────────────────────────┘
```

Two files are your friends on **every** Linux level:

```bash
cat level-goal     # what to do on THIS level and which skill to use
```

On the **Windows** track you're dropped into **PowerShell** instead of bash, and your mission file is:

```powershell
Get-Content C:\GrayWire\$env:USERNAME\level-goal.txt
```

---

## 4. Your very first level (walkthrough)

```bash
$ ssh graywire0@localhost -p 2222
graywire0@localhost's password:      # type: graywire0  (invisible)

# You're in! Read your mission:
$ cat level-goal
GOAL: Read the file ./readme in your home directory ...

# Do what it says:
$ cat readme
Welcome to GrayWire.
The password for the next level (graywire1) is:
    2289c6de878525cc5435567d6aa61413
...

# Log into the next level with that password:
$ ssh graywire1@localhost -p 2222
graywire1@localhost's password:      # paste the password you just found
```

🎉 You just cleared level 0. From here on, the password is **hidden** and you'll use a real skill to find it. Keep `cat level-goal` handy.

---

## 5. Survival commands (in case you get lost)

| Command | What it does |
|---------|--------------|
| `pwd` | print where you are (which directory) |
| `ls -la` | list everything here, including hidden files (names starting with `.`) |
| `cat FILE` | print a file's contents |
| `cat level-goal` | re-read your mission |
| `exit` | leave the current level (drops you back one SSH hop) |
| `clear` | clean up a messy screen |

Stuck on a level? Each one has a **hint and a spoiler-hidden solution** in [linux-track.md](linux-track.md) / [windows-track.md](windows-track.md). Try the hint before the solution — that's where the learning happens.

---

## 6. Tips for brand-new students

- **Read the whole `level-goal`.** It names the exact skill and usually shows the exact command.
- **Copy passwords carefully.** They're 32 characters — select the whole thing, no extra spaces.
- **Keep notes.** Write down each level's password in a text file. Real defenders document *everything*.
- **It's okay to be stuck.** Being stuck, then unstuck, is the entire point. Use the hints.

Ready? Jump to the **[Linux track walkthrough »](linux-track.md)**.
