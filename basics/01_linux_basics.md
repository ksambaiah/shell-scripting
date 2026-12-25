# Linux Basics for Freshers

> **Goal of this session:** understand what an operating system and a shell are, the main Unix/Linux families, and three things you'll use every day: hidden files, `PATH`, and your first shell script.
>
> An OS is not just a bunch of commands. It's an **ecosystem**: kernel, shell, tools, files, users, permissions and packages. Learn how the pieces fit together, not only the commands.

---

## 1. What is an Operating System?

An **Operating System (OS)** is the software that makes a computer usable. It manages the hardware (CPU, memory, disk, network) and gives programs a safe, common way to use it. Without an OS, every program would have to talk to the hardware directly.

**What an OS does:**

| Job | Example |
|---|---|
| Process management | runs many programs at once and shares the CPU between them |
| Memory management | gives each program its own memory and keeps them apart |
| File systems | stores files and directories on disk |
| Device management | keyboards, disks and network cards, through drivers |
| Users and security | logins, passwords, file permissions |
| Networking | TCP/IP, so programs can talk to other machines |

### How the layers fit together

```
+--------------------------------------------------+
|  You (the user)                                   |
+--------------------------------------------------+
|  Applications: vi, ssh, python, browser, ...      |
+--------------------------------------------------+
|  Shell: bash, zsh, sh   <- you type commands here |
+--------------------------------------------------+
|  Kernel: the heart of the OS (Linux, XNU, ...)    |
+--------------------------------------------------+
|  Hardware: CPU, RAM, disk, network                |
+--------------------------------------------------+
```

- **Kernel:** the core of the OS. It talks to the hardware and runs everything else.
- **Shell:** the program that reads your commands and asks the kernel to run them.

### Common operating systems

| OS | Kernel | Notes |
|---|---|---|
| **Linux** | Linux | Servers, cloud, Android phones, and every one of the top 500 supercomputers |
| **Windows** | Windows NT | Desktops, some servers |
| **macOS** | XNU (Mach + BSD) | Certified UNIX, with a polished graphical interface |

---

## 2. Unix, Linux and their families

### A short history

| Year | Event |
|---|---|
| 1969 | **Unix** is created at Bell Labs by Ken Thompson and Dennis Ritchie |
| 1970s–80s | Unix spreads: universities build **BSD**; vendors build their own Unix |
| 1983 | Richard Stallman starts the **GNU project**: free tools (gcc, bash, coreutils, ...) |
| 1989 | The **GPL** licence: anyone may use, change and share the code, but changes must stay open |
| 1991 | **Linus Torvalds** releases the **Linux kernel**, later under GPL v2 |
| Today | **GNU tools + Linux kernel = a Linux distribution** (often called GNU/Linux) |

### Commercial Unix variants

Most of these run only on their vendor's hardware:

| Unix | Vendor | Hardware |
|---|---|---|
| AIX | IBM | IBM Power |
| HP-UX | HP | HP Integrity (Itanium), PA-RISC |
| Solaris | Sun, now Oracle | SPARC (also x86) |
| BSD (FreeBSD, OpenBSD, NetBSD) | Open source | Regular PCs and servers (x86, ARM) |

> **Unix vs Linux:** Linux is **Unix-like**. It follows the same design and almost all the same commands, but it isn't descended from the original Unix code. For day-to-day work, what you learn on one applies to the other.

### Linux distributions and package managers

A **distribution (distro)** is the Linux kernel plus tools, a package manager and support.

| Family | Distributions | Package format | Package tool |
|---|---|---|---|
| **Red Hat (RPM)** | RHEL, Fedora, CentOS Stream, Rocky Linux, AlmaLinux | `.rpm` | `dnf` (older: `yum`), `rpm` |
| **SUSE (RPM)** | SUSE Linux Enterprise, openSUSE | `.rpm` | `zypper`, `rpm` |
| **Debian** | Debian, Ubuntu, Linux Mint | `.deb` | `apt`, `dpkg` |

```bash
# Red Hat family                       # Debian family
sudo dnf install git                   sudo apt install git
rpm -qa | grep git                     dpkg -l | grep git
cat /etc/os-release                    cat /etc/os-release     # which distro am I on?
```

### Licence models

| Model | Examples | What it means |
|---|---|---|
| Free and open source | Fedora, Debian, Ubuntu, Rocky, Alma | Free to use, change and share |
| Paid subscription | RHEL, SUSE Enterprise | The software is open source, but you pay for support, updates and certification |
| Proprietary | AIX, HP-UX, Solaris, Windows, macOS | Licensed from the vendor; source code not available |

> **CentOS note:** CentOS Linux (a free rebuild of RHEL) has ended. CentOS 8 stopped in 2021 and CentOS 7 in 2024. **Rocky Linux** and **AlmaLinux** were created to take its place. **CentOS Stream** continues, as the development preview of the next RHEL.

### macOS

macOS = the **Darwin/XNU kernel** (Mach + BSD) + a BSD userland + Apple's graphical interface. It is certified UNIX, so most commands you learn on Linux also work in the macOS Terminal. Some flags differ, because macOS uses BSD versions of the tools rather than GNU ones.

---

## 3. What is a Shell?

The **shell** is the interface between **you** and the **OS**. It reads a command, finds the program, asks the kernel to run it, and shows you the result.

```
you type ->  ls -l /tmp
shell    ->  finds /usr/bin/ls, asks the kernel to run it with "-l /tmp"
kernel   ->  reads the directory from disk
shell    ->  prints the result, then waits for the next command
```

### Common shells

| Shell | Notes |
|---|---|
| `sh` | The original Bourne shell. Today `/bin/sh` is a **POSIX** shell: `dash` on Ubuntu, `bash` on RHEL |
| **`bash`** | Bourne Again SHell, the default on most Linux systems. **We'll learn this one** |
| `zsh` | Default on macOS since 2019. Very similar to bash |
| `ksh` | Korn shell, common on AIX |
| `csh` / `tcsh` | C-style syntax, older |
| `fish` | User-friendly, but not POSIX compatible |

```bash
echo $SHELL        # your login shell, e.g. /bin/bash
cat /etc/shells    # shells installed on this machine
echo $0            # the shell you're running right now
```

### Getting a shell: your Unix account

To work on a Unix/Linux machine you need an **account**: a **username** plus a **password or SSH key**. When you log in, the system starts a shell for you.

```bash
ssh username@server.example.com    # log in to a remote machine
whoami                             # who am I?
hostname                           # which machine am I on?
pwd                                # where am I? (your home directory after login)
```

The prompt tells you who you are: `$` means a normal user, and `#` means **root** (the administrator, so be careful).

### Commands to start with

| Command | What it does | Example |
|---|---|---|
| `pwd` | Print the current directory | `pwd` |
| `ls` | List files | `ls -l`, `ls -la` |
| `cd` | Change directory | `cd /tmp`, `cd ~`, `cd ..` |
| `mkdir` | Make a directory | `mkdir -p ~/bin` |
| `cp` / `mv` / `rm` | Copy / move or rename / delete | `cp a.txt b.txt` |
| `cat` / `less` | Show a file / page through it | `less /etc/os-release` |
| `head` / `tail` | First / last lines | `tail -f /var/log/messages` |
| `grep` | Search text | `grep -i error app.log` |
| `man` | Manual page | `man ls` (press `q` to quit) |
| `history` | Commands you ran before | `history \| tail` |

---

## 4. The Linux file system

Everything lives in one tree that starts at `/` (root).

| Directory | What's in it |
|---|---|
| `/` | The top of the tree |
| `/home/<user>` | Your **home directory**, written as `~` |
| `/root` | The root user's home |
| `/etc` | System configuration files |
| `/bin`, `/usr/bin` | Commands (`ls`, `cp`, `grep`, ...) |
| `/usr/local/bin` | Commands installed locally by the admin |
| `/var/log` | Log files |
| `/tmp` | Temporary files, often cleared on reboot |
| `/proc` | Live information about processes and the kernel (`cat /proc/cpuinfo`) |
| `/dev` | Devices (disks, terminals) |

**Paths:** an **absolute path** starts at `/` (`/home/sam/notes.txt`). A **relative path** starts from where you are (`notes.txt`, `../other`).

---

## 5. Hidden files (dotfiles)

Files and directories whose names start with a **dot (`.`)** are **hidden**: `ls` doesn't show them. Use `ls -a` to see them.

```bash
ls        # normal files only
ls -a     # also hidden files (and . = this dir, .. = parent dir)
ls -la    # hidden files, with details
```

**Important dotfiles in your home directory:**

| File | Purpose |
|---|---|
| `~/.bashrc` | Runs for every **interactive** bash shell: aliases, functions, `PATH` |
| `~/.bash_profile` | Runs once, at **login**. Usually just loads `~/.bashrc` |
| `~/.bash_history` | Commands you've typed |
| `~/.ssh/` | SSH keys and config. Must be private: `chmod 700 ~/.ssh` |
| `~/.ssh/authorized_keys` | Public keys allowed to log in as you (`chmod 600`) |
| `~/.vimrc` | Settings for the vi/vim editor |

### When do these files run?

```
login (ssh, console)    -> /etc/profile -> ~/.bash_profile -> (usually) ~/.bashrc
new terminal / "bash"   -> ~/.bashrc
script (./myscript.sh)  -> neither (scripts start clean)
```

A typical `~/.bash_profile`:

```bash
# Load .bashrc so login shells get the same settings
if [ -f ~/.bashrc ]; then
    . ~/.bashrc
fi
```

> After editing `~/.bashrc`, load it into your current shell with `source ~/.bashrc`, or just log in again.

---

## 6. PATH: how the shell finds commands

When you type a command such as `ls`, the shell searches a list of directories for a program with that name. That list is the **`PATH`** variable: directories separated by **`:`**.

```bash
$ echo $PATH
/usr/local/bin:/usr/bin:/bin
```

The shell searches **left to right** and runs the **first match**.

```bash
which ls          # /usr/bin/ls : where the command was found
type ls           # also shows aliases and built-ins (e.g. "cd is a shell builtin")
command -v git    # the most portable way, good inside scripts
```

If a command isn't in any `PATH` directory, you get:

```
bash: mycmd: command not found
```

and you have to run it with its path: `./mycmd` or `/home/sam/bin/mycmd`.

### Adding a directory to PATH

**Temporary** (this shell only; lost when you log out):

```bash
export PATH="$PATH:$HOME/bin"
```

**Permanent** (every new shell): add the same line to `~/.bashrc`, then reload it:

```bash
echo 'export PATH="$PATH:$HOME/bin"' >> ~/.bashrc
source ~/.bashrc
```

> **Tips**
> - `$PATH:$HOME/bin` searches your directory **last**, so it can't override system commands. `$HOME/bin:$PATH` searches it **first**.
> - Never put `.` (the current directory) in `PATH`: a malicious `ls` in some folder could run instead of the real one.
> - Use `>>` (append), not `>` (overwrite), or you'll wipe your `~/.bashrc`.

---

## 7. The vi editor: just enough to survive

`vi` (or `vim`) is on every Unix/Linux machine. It has **modes**:

| Mode | How to enter it | What you do there |
|---|---|---|
| **Normal** | `Esc` | Move around, delete, copy, paste |
| **Insert** | `i` (insert), `a` (append), `o` (new line) | Type text |
| **Command** | `:` (from Normal mode) | Save, quit, search and replace |

| Keys | Action |
|---|---|
| `vi file.sh` | Open (or create) a file |
| `i` ... `Esc` | Start typing ... stop typing |
| `:w` / `:q` / `:wq` | Save / quit / save and quit |
| `:q!` | Quit **without** saving |
| `dd` / `yy` / `p` | Delete line / copy line / paste |
| `u` | Undo |
| `/word` then `n` | Search for "word", then the next match |
| `:set number` | Show line numbers |

> Stuck? Press `Esc` a few times, then type `:q!` and Enter.

---

## 8. Hands-on: your first shell script

**Task:** when you log in, greet the user with *Good morning*, *Good afternoon*, *Good evening* or *Good night*, depending on the time.

This exercise uses three skills: **(a)** an editor to write the script, **(b)** shell commands to get the time, **(c)** running it automatically at login.

### Step a: write the script with vi

```bash
mkdir -p ~/bin
vi ~/bin/greet.sh
```

Type this in (press `i` first, `Esc` when done, then `:wq`):

```bash
#!/usr/bin/env bash
# Greet the user based on the time of day.
# Usage: greet.sh [HOUR]   (optional, for testing)

hour=${1:-$(date +%H)}       # first argument, or the current hour
hour=$((10#$hour))           # "08" -> 8 (otherwise a leading 0 means octal)
name=${USER:-$(id -un)}      # user name, even if $USER isn't set

if   (( hour < 5 ));  then greeting="Good night"
elif (( hour < 12 )); then greeting="Good morning"
elif (( hour < 17 )); then greeting="Good afternoon"
elif (( hour < 21 )); then greeting="Good evening"
else                       greeting="Good night"
fi

echo "$greeting, $name!"
```

### Step b: make it executable and test it

```bash
chmod +x ~/bin/greet.sh       # allow it to run
~/bin/greet.sh                # run it with its full path
~/bin/greet.sh 8              # test: Good morning
~/bin/greet.sh 20             # test: Good evening
```

### Step c: run it with just its name, and at every login

```bash
echo 'export PATH="$PATH:$HOME/bin"' >> ~/.bashrc    # put ~/bin on PATH (section 6)
echo '[[ $- == *i* ]] && greet.sh' >> ~/.bash_profile   # run at login, interactive only (section 5)
source ~/.bashrc
greet.sh                                             # works from any directory now
```

Log out and log in again, and you should be greeted.

> **Why `[[ $- == *i* ]]`?** `$-` lists the shell's options, and `i` means *interactive*. Without this check, the greeting would also print during `scp`, `sftp`, `rsync` and `ssh host command`. Those tools expect a silent shell, and they break with errors like:
> ```
> scp: Received message too long 1198485348
> scp: Ensure the remote shell produces no output for non-interactive sessions.
> ```
> (1198485348 is hex `47 6F 6F 64`, the letters **"Good"** from "Good morning".) **Rule:** startup files must not print anything unless the shell is interactive.

> **Why `#!/usr/bin/env bash` and not `#!/bin/sh`?** The script uses bash features (`(( ))`, `10#`). On Ubuntu `/bin/sh` is `dash`, which doesn't have them, so the script would fail there.

---

## 9. Quick quiz

1. What is the difference between the **kernel** and the **shell**?
2. Name two RPM-based and two Debian-based distributions. Which package tool does each family use?
3. Why doesn't `ls` show `.bashrc`? How do you see it?
4. `PATH=/usr/bin:/usr/local/bin`, and both directories contain a program called `tool`. Which one runs? How do you check?
5. You added `export PATH=$PATH:~/bin` at the prompt. After logging out and back in, it's gone. Why, and how do you fix it?
6. In vi, how do you quit **without** saving?
7. What does `${1:-$(date +%H)}` mean?

<details>
<summary>Answers</summary>

1. The kernel manages the hardware and runs programs. The shell reads your commands and asks the kernel to run them.
2. RPM: RHEL, Rocky, Alma, Fedora, SUSE (`dnf`/`yum`, `zypper`). Debian: Debian, Ubuntu, Mint (`apt`).
3. Names starting with `.` are hidden. Use `ls -a`.
4. `/usr/bin/tool`, because it comes first in PATH. Check with `which tool` or `type tool`.
5. Changes at the prompt last only for that shell. Add the line to `~/.bashrc`.
6. `Esc`, then `:q!`.
7. Use the first argument `$1`. If it's empty, use the output of `date +%H` (the current hour).

</details>

---

## Further reading

- **"The Linux Command Line"** by William Shotts: free at linuxcommand.org
- **MIT "The Missing Semester"**: *The Shell* and *Shell Tools and Scripting* lectures
- **ShellCheck** (shellcheck.net): checks your scripts for common mistakes
- `man bash`, `man ls`, `man hier` (the file system layout)
