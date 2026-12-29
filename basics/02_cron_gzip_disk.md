# Logs, gzip, cron and Disk Space

> **Goal of this session:** keep log files from filling the disk. You'll compress files with `gzip`, identify files with `file`, schedule jobs with `cron`, rotate logs (by hand, then with `logrotate`), and find what is using disk space with `df` and `du`.
>
> **Think like a developer:** if your program writes a log, plan from day one how that log is **rotated**, **compressed** and **deleted**. A full disk is one of the most common causes of production outages.

---

## 0. Get a Linux server to practise on

You don't need your own server. These run in the browser:

| Site | What you get | Cost |
|---|---|---|
| [sadservers.com](https://sadservers.com/) | Real "broken server" scenarios to fix ("LeetCode for Linux") | Free scenarios available |
| [labs.iximiuz.com](https://labs.iximiuz.com/) | Spin up a fresh Linux box (playgrounds), plus tutorials and challenges | Free tier |
| [killercoda.com](https://killercoda.com/) | Browser-based Linux and Ubuntu playgrounds | Free |

On your own laptop:

| Tool | What you get |
|---|---|
| `multipass launch --name lab` (Canonical Multipass) | An Ubuntu VM on Mac, Windows or Linux in a minute |
| `docker run -it --rm rockylinux:9 bash` | A throwaway Rocky Linux shell, if you have Docker |

> Break things on purpose. Practice servers exist so that `rm` mistakes cost you nothing.

---

## 1. The problem: log files grow forever

Programs write **logs**: normal output ("request served") and errors ("database unreachable"). A busy program can write gigabytes a day.

```
Day 1      app.log     50 MB
Month 1    app.log    1.5 GB
Month 6    app.log      9 GB
Year 2     app.log     36 GB   ->  disk full  ->  everything on the server stops
```

When the disk is full, the program can't write its log, databases can't save data, and often nobody can even log in.

**Question:** how do we keep the log at a reasonable size?

| Idea | What we do | What goes wrong |
|---|---|---|
| **1. Compress it** | `gzip app.log` | The program is still writing to `app.log`. Once it's compressed (and renamed to `.gz`), the program can't keep appending to it |
| **2. Rotate it daily, then compress** | Every night: move today's log aside, start a fresh `app.log`, compress yesterday's | Works for months, but the compressed files pile up. After a couple of years, *they* fill the disk |
| **3. Rotate, compress and delete old copies** | Same as idea 2, plus delete compressed copies older than 7 days | **This is the standard answer.** It's exactly what the `logrotate` tool does |

```
app.log                 <- the program writes here (always the same name)
app.log.2026-12-25.gz   <- yesterday, compressed
app.log.2026-12-24.gz
...
app.log.2026-12-19.gz   <- 7 days ago: the oldest we keep
app.log.2026-12-18.gz   <- older than 7 days: deleted
```

To build this we need three tools: **gzip** (compress), **cron** (run it every day) and **find** (delete the old copies).

---

## 2. Compressing files with gzip

`gzip` is the standard compressor. It's installed on every Linux and Unix system.

```bash
gzip app.log          # compress: creates app.log.gz and REMOVES app.log
gzip -k app.log       # keep the original too (-k = keep)
gunzip app.log.gz     # uncompress: gives back app.log (same as gzip -d)
gzip -l app.log.gz    # show the compression ratio
gzip -9 big.log       # best compression (slower); -1 = fastest; the default is -6
```

Real example: a 1.4 MB log of repeated lines.

```
$ ls -lh app.log app.log.gz
1.4M app.log
 62K app.log.gz

$ gzip -l app.log.gz
  compressed uncompressed  ratio uncompressed_name
       63758      1425555  95.5% app.log
```

Text logs repeat themselves a lot, so they compress very well: **90–95% smaller** is normal.

### Read compressed files without uncompressing them

| Command | Like | Example |
|---|---|---|
| `zcat` | `cat` | `zcat app.log.gz \| head` |
| `zless` | `less` | `zless app.log.gz` |
| `zgrep` | `grep` | `zgrep -c "ERROR" app.log.*.gz` |

```bash
$ zgrep -c "status=200" app.log.gz
20000
```

### gzip compresses one file at a time; use tar for directories

```bash
tar czf logs.tar.gz logs/      # c = create, z = gzip, f = file name
tar tzf logs.tar.gz            # t = list the contents
tar xzf logs.tar.gz            # x = extract
```

### Other compressors you'll meet

| Tool | Extension | Notes |
|---|---|---|
| `gzip` | `.gz` | Fast, everywhere. The default choice |
| `bzip2` | `.bz2` | Smaller than gzip, slower |
| `xz` | `.xz` | Much smaller, much slower to compress. Used for software packages |
| `zstd` | `.zst` | Very fast and small. Increasingly common |
| `zip` | `.zip` | Archive and compress in one. Common with Windows users |

---

## 3. What kind of file is this? The `file` command

The **name** of a file says nothing reliable about what's inside it. Anyone can name a text file `report.gz`. The `file` command looks at the **contents**, especially the first few bytes (the "magic number"), and tells you what the file really is.

```bash
$ file app.log app.log.gz
app.log:    ASCII text
app.log.gz: gzip compressed data, was "app.log", last modified: Sat Dec 26 03:21:40 2026, from Unix, original size modulo 2^32 1425555

$ echo "hello" > fake.gz       # someone named a text file .gz
$ file fake.gz
fake.gz: ASCII text            # file isn't fooled
```

Every gzip file starts with the bytes `1f 8b` (octal `037 213`):

```bash
$ od -c app.log.gz | head -1
0000000  037 213  \b  \b 304   2   /   k  \0 003   a   p   p   .   l   o
```

Other handy examples: `file /bin/ls` (an executable), `file photo.jpg`, `file -z app.log.gz` (looks *inside* the compressed file).

---

## 4. Scheduling jobs with cron

**cron** is a background service that runs commands on a schedule: every minute, hourly, daily, weekly, or at any time you choose. Each user has their own schedule, called a **crontab** (cron table).

```bash
crontab -e     # edit your crontab (opens an editor)
crontab -l     # list your crontab
crontab -r     # REMOVE your whole crontab. Careful: there's no undo
```

### The five time fields

```
 ┌───────────── minute        (0-59)
 │ ┌─────────── hour          (0-23)
 │ │ ┌───────── day of month  (1-31)
 │ │ │ ┌─────── month         (1-12)
 │ │ │ │ ┌───── day of week   (0-7, both 0 and 7 = Sunday)
 │ │ │ │ │
 *  *  *  *  *   command to run
```

`*` means "every". `*/15` means "every 15". `1-5` is a range, and `1,15` is a list.

| Schedule | Crontab line |
|---|---|
| Every minute | `* * * * * /home/sam/bin/check.sh` |
| Every 15 minutes | `*/15 * * * * /home/sam/bin/check.sh` |
| Every day at 02:30 | `30 2 * * * /home/sam/bin/backup.sh` |
| Weekdays at 09:00 | `0 9 * * 1-5 /home/sam/bin/report.sh` |
| 1st of every month, midnight | `0 0 1 * * /home/sam/bin/monthly.sh` |
| Once at every boot | `@reboot /home/sam/bin/start.sh` |
| Shortcuts | `@hourly`, `@daily`, `@weekly`, `@monthly` |

> Check your schedule at [crontab.guru](https://crontab.guru/): paste an expression and it says in plain English when it will run.

### cron gotchas (where most beginners get stuck)

1. **cron has an almost empty environment.** It doesn't read your `~/.bashrc`, and `PATH` is usually just `/usr/bin:/bin`. **Use full paths** for scripts and commands.
2. **`%` means "new line" in a crontab.** Write `date +\%F`, not `date +%F`, in a crontab line. Better: put the logic in a script and call the script.
3. **Output goes nowhere,** or into local mail. Always redirect it so you can see what happened:
   ```
   30 2 * * * /home/sam/bin/backup.sh >> /home/sam/backup.log 2>&1
   ```
4. **The script must be executable** (`chmod +x`), and should start with a shebang (`#!/usr/bin/env bash`).
5. **Test the command by hand first,** ideally with a minimal environment: `env -i /home/sam/bin/backup.sh`.

### System-wide cron

| Location | Used for |
|---|---|
| `/etc/crontab`, `/etc/cron.d/*` | System jobs. These have an extra **user** field: `0 3 * * * root /usr/local/bin/cleanup.sh` |
| `/etc/cron.daily/`, `cron.hourly/`, `cron.weekly/` | Put an executable script here and it runs at that interval |

Did my job run?

```bash
grep CRON /var/log/cron        # RHEL / Rocky / Alma (service name: crond)
journalctl -u cron --since today   # Ubuntu / Debian (service name: cron)
```

> Newer systems also have **systemd timers** (`systemctl list-timers`), a more modern alternative to cron. cron is still everywhere, so learn it first.

---

## 5. Hands-on: build your own log rotation (idea 3)

Script `~/bin/rotate_log.sh`:

```bash
#!/usr/bin/env bash
# Rotate a log file once a day: save today's copy, empty the live file,
# compress the copy, and delete compressed copies older than DAYS.
# Usage: rotate_log.sh /path/to/app.log [DAYS]   (default DAYS=7)
set -euo pipefail

log=${1:?usage: rotate_log.sh LOGFILE [DAYS]}
keep=${2:-7}

[[ -f $log ]] || { echo "no such file: $log" >&2; exit 1; }

rotated="$log.$(date +%F)"            # app.log.2026-12-26
if [[ -e $rotated.gz ]]; then
    echo "already rotated today: $rotated.gz"
    exit 0
fi

cp -p -- "$log" "$rotated"   # copy first...
: > "$log"                   # ...then empty the live file; the program keeps writing to it
gzip -- "$rotated"           # -> app.log.2026-12-26.gz

# delete compressed copies older than $keep days
find "$(dirname -- "$log")" -maxdepth 1 -name "$(basename -- "$log").*.gz" -mtime +"$keep" -print -delete
```

Try it:

```bash
chmod +x ~/bin/rotate_log.sh
mkdir -p ~/lab && seq 1 50000 | sed 's/^/line /' > ~/lab/app.log      # fake log
echo old | gzip > ~/lab/app.log.2026-12-15.gz
touch -t 202612150300 ~/lab/app.log.2026-12-15.gz                     # pretend it's 11 days old

~/bin/rotate_log.sh ~/lab/app.log
ls -l ~/lab
```

Expected: the 11-day-old file is deleted (`-print` shows its name), `app.log` is now empty, and `app.log.<today>.gz` is created. Running it a second time the same day just says `already rotated today`.

Schedule it every night at 00:05:

```
5 0 * * * /home/sam/bin/rotate_log.sh /home/sam/lab/app.log 7 >> /home/sam/lab/rotate.log 2>&1
```

### Why "copy, then empty" instead of `mv`?

A running program writes to the **file it opened**, not to a *name*. If you `mv app.log app.log.old`, the program keeps writing into `app.log.old`, and the new `app.log` stays empty. Copying and then emptying with `: > app.log` keeps the program writing to the same file.

The catch: lines written in the tiny gap between `cp` and `: >` are lost. That's acceptable for most logs. The cleaner way is to rename the file and then tell the program to **reopen its log** (often a `kill -HUP <pid>` or a `reload` command). `logrotate` supports both approaches.

---

## 6. The real tool: logrotate

Every Linux server already has **logrotate**. It runs once a day (from `/etc/cron.daily/logrotate`, or the `logrotate.timer` systemd timer on newer systems) and rotates the system's logs. You add your own app with a small config file:

`/etc/logrotate.d/myapp`

```
/var/log/myapp/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    copytruncate
    dateext
}
```

| Directive | Meaning |
|---|---|
| `daily` | Rotate every day (or `weekly`, `monthly`, `size 100M`) |
| `rotate 7` | Keep 7 old copies; delete older ones |
| `compress` | gzip the old copies |
| `delaycompress` | Leave the newest old copy uncompressed for one day |
| `missingok` | No error if the log is missing |
| `notifempty` | Don't rotate an empty log |
| `copytruncate` | Copy, then empty the live file, like our script |
| `dateext` | Name copies `app.log-20261226` instead of `app.log.1` |

> In logrotate files, a `#` comment must be on its own line. A comment after a directive (`rotate 7  # keep a week`) makes logrotate fail.

```bash
sudo logrotate -d /etc/logrotate.d/myapp    # dry run: shows what it would do
sudo logrotate -f /etc/logrotate.d/myapp    # force a rotation now
```

Instead of `copytruncate`, apps that can reopen their log use:

```
    postrotate
        systemctl reload myapp
    endscript
```

> Our script from section 5 is the "how it works" version. On real servers, use **logrotate**.

---

## 7. Disk partitions: why one disk becomes several "rooms"

A disk can be split into **partitions**, and each partition holds its own **file system**, **mounted** at a directory. Think of a house: one building, divided into a kitchen, bedrooms and a store room. If the store room overflows with boxes, you can still cook in the kitchen.

```
Disk /dev/sda (500 GB)
├── /dev/sda1   1 GB    /boot      boot files
├── /dev/sda2  50 GB    /          the OS
├── /dev/sda3 100 GB    /var       logs, databases
└── /dev/sda4 349 GB    /home      users' files
```

**Why bother?**

| Reason | Example |
|---|---|
| **A full partition doesn't stop everything** | A runaway log fills `/var`, but `/` still has space, so you can still log in and fix it |
| **Damage is contained** | File system corruption in `/home` doesn't touch the OS on `/` |
| **Different settings per use** | `/tmp` can be mounted `noexec` (no programs run from it) for security |
| **Reinstall without losing data** | Wipe and reinstall `/`, but keep `/home` |

> **Partitions are not backups.** If the whole **physical disk** dies, every partition on it is gone. Protect against that with **RAID** (several disks) and **backups** (copies elsewhere).

```bash
lsblk              # disks and partitions as a tree
df -hT             # mounted file systems, with their type (xfs, ext4, ...)
mount | column -t  # what is mounted where, with options
```

> Servers often use **LVM** (Logical Volume Manager) instead of fixed partitions, so a "room" can be resized later. Same idea, more flexible.

---

## 8. How full is the disk? `df`

`df` (*disk free*) shows the size, used space and free space of each mounted file system.

```bash
$ df -h
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda2        50G   21G   29G  42% /
/dev/sda3       100G   86G   14G  86% /var
/dev/sda4       349G  120G  229G  35% /home
```

`-h` means *human-readable* (G, M instead of raw blocks).

### Why monitoring alerts at 80%, not 95%

**Alerts are about time to act.** Say `/var` is 500 GB and grows by **10 GB a day**:

| Alert at | Space left | Time before the disk is full |
|---|---|---|
| **80%** | 100 GB | **10 days**: plan calmly, clean up, add disk |
| 90% | 50 GB | 5 days |
| 95% | 25 GB | **2.5 days**: a weekend is enough to cause an outage |

Most teams use two levels: **warning around 80%** and **critical around 90%**.

### Full, but `df` shows free space? Check inodes

Every file uses one **inode**. Millions of tiny files can use up all the inodes while gigabytes are still free, and then "No space left on device" appears anyway.

```bash
df -i      # inode usage per file system (look at IUse%)
```

---

## 9. What is using the space? `du`

`du` (*disk usage*) shows how much space a directory or file takes.

```bash
du -sh /var/log                    # total for one directory (-s = summary)
du -sh /var/log/* | sort -h        # each item inside, smallest to largest
du -h -d 1 /var | sort -h          # one level deep (-d = depth)
du -xh -d 1 / 2>/dev/null | sort -h | tail -10   # biggest top-level dirs; -x = stay on this file system
```

**Drill down:** run `du -h -d 1` on the biggest directory, then on the biggest one inside that, and so on until you find the culprit.

Find large files directly:

```bash
find /var -xdev -type f -size +500M -exec ls -lh {} + 2>/dev/null
```

> Tip: `ncdu` (if installed) is an interactive `du`: browse with arrow keys, sorted by size.

### The mystery: `df` says full, `du` can't find it

Someone deleted a huge log with `rm`, but the program still has it **open**. The space isn't freed until the program closes the file. `du` can't see deleted files, so the numbers don't add up.

```bash
sudo lsof +L1                 # open files that have been deleted (link count 0)
```

Fix: restart (or reload) the program that holds it. Next time, **empty** a live log with `: > app.log` instead of deleting it with `rm`.

---

## 10. Putting it together: a disk-full checklist

```
1. df -h                       -> which file system is full?
2. df -i                       -> or is it out of inodes?
3. du -xh -d 1 <mount> | sort -h   -> which directory? Keep drilling down
4. find <dir> -xdev -size +500M    -> which files?
5. sudo lsof +L1               -> deleted files still held open?
6. Fix: compress / rotate / delete old logs; set up logrotate so it doesn't come back
```

---

## 11. Quick quiz

1. Why can't we just `gzip` a log file that a program is still writing to?
2. What does `gzip app.log` do to the original file? How do you keep it?
3. A file is named `data.gz`, but `gunzip` says "not in gzip format". What command tells you what it really is?
4. Write a crontab line that runs `/opt/bin/cleanup.sh` every Sunday at 03:00.
5. Your script works when you run it by hand, but not from cron. Name two likely reasons.
6. Why delete compressed logs older than 7 days, instead of keeping them all?
7. Give two reasons to put `/var` on its own partition.
8. Why do alerts fire at 80% instead of 95%?
9. `df` shows `/var` 100% full, but `du -sh /var` adds up to much less. What is a likely cause, and how do you check?
10. Which tool, already installed on every Linux server, does rotation, compression and cleanup for you?

<details>
<summary>Answers</summary>

1. The program keeps writing to the open file. After compression the original is gone (replaced by `.gz`), so the program can't append to it any more.
2. It replaces `app.log` with `app.log.gz`. Use `gzip -k app.log` to keep the original.
3. `file data.gz`.
4. `0 3 * * 0 /opt/bin/cleanup.sh >> /tmp/cleanup.log 2>&1` (Sunday = 0 or 7).
5. Any two of: `PATH` is minimal (use full paths); `~/.bashrc` isn't read; an unescaped `%`; the script isn't executable; you can't see errors because output isn't redirected.
6. Otherwise the compressed files keep piling up and fill the disk eventually (idea 2's problem).
7. A full `/var` (logs) won't stop the OS on `/`; damage is contained; you can use different mount options.
8. To leave time to act. At 10 GB/day on 500 GB, 80% leaves about 10 days; 95% leaves about 2.5.
9. A deleted file is still held open by a program. Check with `sudo lsof +L1`, then restart that program.
10. `logrotate`.

</details>

---

## Further reading

- `man gzip`, `man file`, `man 5 crontab` (the crontab format), `man logrotate`, `man df`, `man du`
- [crontab.guru](https://crontab.guru/): explains cron expressions in plain English
- **"The Linux Command Line"** by William Shotts: chapters on archiving and compression, and on storage media
- [sadservers.com](https://sadservers.com/): several scenarios are exactly "the disk is full, fix it"
