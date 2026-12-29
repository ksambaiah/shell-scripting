# Installing the Java JDK from a tar.gz, and Hard vs Soft Links

> **Goal of this session:** install a JDK by hand from a `.tar.gz` file, set it up for all users with `JAVA_HOME` and `PATH`, and understand the **symbolic link** trick that makes upgrades a one-line change. Then learn how **hard** and **soft** links really work (inodes).

---

## 1. Ways to install Java

| Method | Example | Good for |
|---|---|---|
| **Distribution package** (OpenJDK) | `sudo dnf install java-21-openjdk-devel` / `sudo apt install openjdk-21-jdk` | Most servers: updated with the OS |
| **Vendor package** (`.rpm` / `.deb`) | Oracle's `jdk-27_linux-x64_bin.rpm` | A specific vendor or version, still tracked by the package manager |
| **Archive** (`.tar.gz`) | Oracle's `jdk-27_linux-x64_bin.tar.gz` | Any Linux, no root package manager needed, **several versions side by side**. *This session* |

> A `.tar.gz` is **not a package**. It's just an archive: you extract the files yourself, and the package manager doesn't know about them, so `dnf update` won't update them. Upgrades are your job, and that's where the symbolic link helps.

> **Licence:** Oracle JDK is free to use under Oracle's No-Fee Terms and Conditions for current releases, but read the licence before using it in production. Fully open-source builds of the same code are available from your distribution or from [Eclipse Temurin](https://adoptium.net/).

Download page: <https://www.oracle.com/java/technologies/downloads/>

---

## 2. Download the archive

First check your CPU type, because the file name depends on it:

```bash
uname -m        # x86_64 -> use "x64" files;  aarch64 -> use "aarch64" files
```

```bash
cd /tmp
curl -fsSL -o jdk-27_linux-x64_bin.tar.gz \
     https://download.oracle.com/java/27/latest/jdk-27_linux-x64_bin.tar.gz
```

| Option | Meaning |
|---|---|
| `-f` | **Fail** on HTTP errors (404, 403) instead of saving the error page as your file |
| `-s` | **Silent**: no progress bar |
| `-S` | Still **show errors** when silent. Without it, `-s` hides failures too |
| `-L` | **Follow redirects**: download sites often redirect to a mirror |
| `-o FILE` | Save to this file name (`-O` uses the name from the URL) |

> **Why `-f` matters:** with plain `curl -s -o`, a wrong URL silently saves an HTML "404 Not Found" page as `jdk...tar.gz`. Then `tar` fails with `gzip: stdin: not in gzip format`. Check with the `file` command from session 02: `file jdk-27_linux-x64_bin.tar.gz` should say `gzip compressed data`, not `HTML document`.

### Verify the download (checksum)

Oracle publishes a SHA-256 checksum next to each file (same URL, plus `.sha256`):

```bash
curl -fsSL -o jdk.sha256 https://download.oracle.com/java/27/latest/jdk-27_linux-x64_bin.tar.gz.sha256
echo "$(cat jdk.sha256)  jdk-27_linux-x64_bin.tar.gz" | sha256sum -c -
# jdk-27_linux-x64_bin.tar.gz: OK
```

`OK` means the file is complete and unmodified. (Two spaces between the hash and the file name.)

---

## 3. Extract it into /opt

`/opt` is the standard place for add-on software that doesn't come from the package manager.

```bash
tar tzf jdk-27_linux-x64_bin.tar.gz | head -1     # look first: the top-level directory name
# jdk-27.0.1/

sudo tar xzf jdk-27_linux-x64_bin.tar.gz -C /opt  # x = extract, z = gzip, f = file, -C = into /opt
ls -ld /opt/jdk-*
# drwxr-xr-x. 9 root root 4096 Dec 29 10:00 /opt/jdk-27.0.1
```

> The directory name includes the exact version (`jdk-27.0.1`, `jdk-27.0.2`, ...). **Use the name `tar tzf` shows you.** The examples below use `jdk-27.0.1`.

---

## 4. The symbolic-link trick: `/opt/jdk`

Create a **symbolic link** called `/opt/jdk` that points to the versioned directory:

```bash
sudo ln -sfn /opt/jdk-27.0.1 /opt/jdk
ls -l /opt/jdk
# lrwxrwxrwx. 1 root root 15 Dec 29 10:01 /opt/jdk -> /opt/jdk-27.0.1
```

Everything else (`JAVA_HOME`, scripts, services) refers to **`/opt/jdk`**, never to the version.

**Upgrading later is one command:**

```bash
sudo tar xzf jdk-28_linux-x64_bin.tar.gz -C /opt   # extract the new version next to the old one
sudo ln -sfn /opt/jdk-28.0.1 /opt/jdk              # repoint the link
java -version                                       # now 28; nothing else changed
```

Rolling back is the same command pointing back at `jdk-27.0.1`. Delete the old directory only once you're happy.

> **Why `-n`?** Without it, `ln -sf /opt/jdk-28.0.1 /opt/jdk` follows the existing `/opt/jdk` link into the old directory. It creates `/opt/jdk-27.0.1/jdk-28.0.1` there, and `/opt/jdk` still points to 27, with no error message. `-n` treats the existing link as a plain file and replaces it. `-f` replaces it without asking.

---

## 5. Set JAVA_HOME and PATH

### Where to put it

| File | Affects | Notes |
|---|---|---|
| `~/.bashrc` | **Only you** | Fine for a personal install |
| `/etc/profile` | **All users** (login shells) | Works, but OS updates may change this file |
| **`/etc/profile.d/java.sh`** | **All users** (login shells) | **Recommended:** `/etc/profile` loads every `*.sh` file in this directory. Your change lives in its own file |

### Create `/etc/profile.d/java.sh`

```bash
sudo tee /etc/profile.d/java.sh > /dev/null <<'EOF'
# Java from /opt/jdk (a symlink to the current version)
export JAVA_HOME=/opt/jdk
export PATH="$JAVA_HOME/bin:$PATH"
EOF
```

(`sudo echo ... > /etc/...` does not work: the `>` redirection is done by *your* shell, which isn't root. `sudo tee` writes the file as root.)

**Line by line:**

| Line | What it does |
|---|---|
| `export JAVA_HOME=/opt/jdk` | Sets where Java is installed. Tools like Maven, Gradle and Tomcat read `JAVA_HOME`. `export` makes it visible to the programs you start |
| `export PATH="$JAVA_HOME/bin:$PATH"` | Puts Java's `bin` (with `java`, `javac`, `jar`, ...) **in front of** the existing PATH, so this JDK wins over any older `/usr/bin/java` |

> **Front or back of PATH?** The shell runs the **first** match (session 01). `PATH=$PATH:$JAVA_HOME/bin` puts the new JDK **last**, so if the OS already has a `/usr/bin/java`, the old one keeps running. Put `$JAVA_HOME/bin` first.

> **Don't set `CLASSPATH=$JAVA_HOME/lib`.** Since Java 9, the JDK finds its own libraries; it never needs `CLASSPATH`. Worse, once `CLASSPATH` is set it **replaces** the default (the current directory `.`), so running your own class breaks:
> ```
> $ CLASSPATH=$JAVA_HOME/lib java Hello
> Error: Could not find or load main class Hello
> $ java Hello                        # with CLASSPATH unset
> Hello from Java
> ```
> Give each application its classpath when you run it: `java -cp app.jar:lib/* com.example.Main`.

### Load it and verify

```bash
source /etc/profile.d/java.sh     # or log out and back in
echo $JAVA_HOME                   # /opt/jdk
which java                        # /opt/jdk/bin/java
readlink -f "$(which java)"       # /opt/jdk-27.0.1/bin/java  (follows the symlink)
java -version
javac -version
```

---

## 6. Links: hard and soft (symbolic)

### First: what is a file, really?

On a Linux file system, a file's **data and details** (size, owner, permissions, where the blocks are on disk) live in an **inode**, identified by a number. A **file name** is just a directory entry that **points to an inode**. One inode can have several names.

```
 name "original.txt" ─┐
                      ├──► inode 77465147  (data: "version 1", size, owner, ...)
 name "hard.txt"     ─┘
                           link count = 2

 name "soft.txt" ──► the name "original.txt"   (a symlink stores a path, not an inode)
```

```bash
ls -i      # show inode numbers
ls -li     # inode number + long listing; the 3rd column is the link count
stat file  # all inode details
```

### Hard link: another name for the same inode

```bash
echo "version 1" > original.txt
ln original.txt hard.txt          # hard link (no -s)
ls -li original.txt hard.txt
# 77465147 -rw-r--r-- 2 sam sam 10 Dec 29 12:23 hard.txt
# 77465147 -rw-r--r-- 2 sam sam 10 Dec 29 12:23 original.txt
#    ^ same inode                ^ link count 2
```

- Both names are **equal**: neither is the "original". Changing the data through one is visible through the other.
- Deleting (`rm`) removes **one name** and lowers the link count. The data is freed only when the count reaches **0** (and no program still has the file open; see "df says full, du can't find it" in session 02).

```bash
rm original.txt
cat hard.txt          # version 1 : still there
```

### Soft (symbolic) link: a pointer to a name

```bash
echo "version 1" > original.txt
ln -s original.txt soft.txt       # symbolic link (-s)
ls -l soft.txt
# lrwxrwxrwx 1 sam sam 12 Dec 29 12:23 soft.txt -> original.txt
```

- A symlink is a tiny file that stores a **path**. Opening it follows that path.
- If the target is deleted or renamed, the link is **broken** ("dangling"):

```bash
rm original.txt
cat soft.txt
# cat: soft.txt: No such file or directory
ls -l soft.txt
# soft.txt -> original.txt       <- the link still exists, it points to nothing
```

### Side by side

| | Hard link | Soft (symbolic) link |
|---|---|---|
| Command | `ln target name` | `ln -s target name` |
| Points to | The **inode** (the data) | A **path** (a name) |
| Same inode number? | Yes | No: it has its own inode |
| Target deleted or renamed | Still works (data kept) | **Broken** link |
| Across file systems / partitions | **No**: inode numbers are per file system | Yes |
| Link to a directory | **No** (`ln: d: Is a directory`) | Yes (like `/opt/jdk`) |
| How it shows in `ls -l` | A normal file, link count > 1 | `l...` and `name -> target` |
| Typical use | Backups and snapshots that share unchanged files | Version switching (`/opt/jdk`), shortcuts, config files |

### Gotchas

1. **Relative symlink targets are relative to the link's directory,** not to where you ran `ln`. `ln -s jdk-27.0.1 /opt/jdk` creates `/opt/jdk -> jdk-27.0.1`, meaning `/opt/jdk-27.0.1`. That's correct by luck. When in doubt, use absolute paths (`ln -s /opt/jdk-27.0.1 /opt/jdk`).
2. **Some editors break hard links.** Tools that write a new file and rename it over the old one (`sed -i`, some editor settings) give the name a **new inode**, and the other hard link keeps the old content:
   ```bash
   echo v1 > a.txt; ln a.txt b.txt
   sed -i 's/v1/v2/' a.txt
   ls -i a.txt b.txt          # different inode numbers now
   cat a.txt b.txt            # v2, then v1
   ```
3. **Repointing a symlink to a directory needs `ln -sfn`** (section 4).
4. **Find where a link really goes:** `readlink -f /opt/jdk` follows every link to the final path.

---

## 7. Quick quiz

1. Why use `curl -fsSL` rather than just `curl -s`?
2. The download "worked" but `tar` says `not in gzip format`. What happened, and which command confirms it?
3. Why extract to `/opt/jdk-27.0.1` and also create `/opt/jdk`?
4. What's wrong with `sudo ln -sf /opt/jdk-28.0.1 /opt/jdk` when `/opt/jdk` already points to 27?
5. You added `PATH=$PATH:$JAVA_HOME/bin`, but `java -version` still shows Java 11. Why?
6. Why is `CLASSPATH=$JAVA_HOME/lib` a bad idea?
7. `~/.bashrc` vs `/etc/profile.d/java.sh`: who is affected by each?
8. You delete a file that has a hard link. Is the data gone? What if it only had a symlink?
9. Can you hard-link a file on `/home` to a name on `/var`? Why not?

<details>
<summary>Answers</summary>

1. `-f` fails on HTTP errors instead of saving the error page; `-S` still shows errors in silent mode; `-L` follows redirects.
2. An HTML error page was saved under the `.tar.gz` name (no `-f`, or a wrong URL). `file jdk-27_linux-x64_bin.tar.gz` says `HTML document`.
3. The versioned directory allows several versions side by side. `/opt/jdk` is a stable name used everywhere, so upgrading means repointing one link.
4. Without `-n`, `ln` follows the existing link and creates `jdk-28.0.1` *inside* `/opt/jdk-27.0.1`. `/opt/jdk` still points to 27. Use `ln -sfn`.
5. An older `/usr/bin/java` comes earlier in PATH, and the first match wins. Use `PATH=$JAVA_HOME/bin:$PATH`.
6. The JDK doesn't need it, and setting `CLASSPATH` replaces the default `.`, so `java MyClass` can't find classes in the current directory.
7. `~/.bashrc`: only you. `/etc/profile.d/java.sh`: every user, at login.
8. Hard link: the data stays, reachable by the other name (link count 2 → 1). Symlink only: the data is freed (link count 1 → 0) and the symlink becomes broken.
9. No. Inode numbers are only unique within one file system, so a hard link can't cross file systems. Use a symlink.

</details>

---

## Further reading

- `man ln`, `man readlink`, `man stat`, `man curl`, `man tar`
- **"The Linux Command Line"** by William Shotts: chapter "Manipulating Files and Directories" (hard and symbolic links)
- Oracle JDK installation guide (on the Java downloads page): installing on Linux from archive files
