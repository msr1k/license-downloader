# license-downloader

`license-downloader` is a Ruby gem that provides a command‑line tool for downloading license files from a given URL,
try to get the most relavant license file using given arguments, and generating a detailed structured report.

This gem installs the `license-downloader` executable,
allowing you to automate license retrieval for packages, libraries, or build pipelines.

---

## ✨ Features

- Download license files from any URL  
    - Try to download from specified name and version from tag information
        - If there are no tags that matches specified version and name,
          this tool try to download license file from `main` or `master` branch.
    - Try to download specified license type (MIT, Apache, BSD, etc.)  
        - If you specify MIT, and the repository have both LICENSE-APACHE and LICENSE-MIT,
          this tool downloads LICENSE-MIT
- Output a detailed structured report to STDOUT  
- Return meaningful exit codes for CI/CD usage  
- Simple and predictable CLI powered by Ruby’s `optparse`

---

## 📦 Installation

```bash
gem install license-downloader
```

After installation, the `license-downloader` command becomes available in your shell.

---

## 🚀 Usage

```bash
license-downloader [options]
```

All options are **required**.

---

## 🔧 Options

| Option | Description |
|--------|-------------|
| `-u`, `--url URL` | URL of the license file to download |
| `-n`, `--name NAME` | Package or project name |
| `-v`, `--version VERSION` | Version string |
| `-t`, `--type TYPE` | License type (see list below) |
| `-o`, `--out OUTDIR` | Output directory |

---

## 📚 Supported License Types

You may specify any of the following license types (case‑insensitive):

- APACHE  
- BSD2  
- BSD3  
- BSL  
- CC0  
- ISC  
- MIT  
- MPL  
- 0BSD  
- ZLIB  

Example:

```bash
--type MIT
--type apache
--type bsd3
```

All are accepted.

---

## 📝 Example

```bash
license-downloader \
  --url https://github.com/someone/{some-lib} \
  --name {some-sub-lib} \
  --version 1.2.3 \
  --type MIT \
  --out ./licenses
```

This will:

1. Download the license file from the given URL  
    - Try to find tags below
        - `v1.2.3` (only when `{some-lib}` and `{some-sub-lib}` are same)
        - `1.2.3`  (only when `{some-lib}` and `{some-sub-lib}` are same)
        - `{some-sub-lib}-v1.2.3`
        - `{some-sub-lib}-1.2.3`
        - `{some-lib}-{some-sub-lib}-v1.2.3` (only when `{some-lib}` and `{some-sob-lib}` are different)
        - `{some-lib}-{some-sub-lib}-1.2.3`  (only when `{some-lib}` and `{some-sob-lib}` are different)
    - It will download MIT-ish license file if it exists (`LICENSE-MIT` is most prioritized to download)

2. Save the processed result into `./licenses`  

3. Print a detailed report to STDOUT  
    - Result
    - All mached tags (including ballback branchs `main` or `master`)
    - All license file candidates and its score for each tag attempt made

    An real report example:

    ```
    $ license-downloader -u https://github.com/msr1k/git-wire -n git-wire -v 1.5.0 -t mit -o licenses
    - tag: v1.5.0 (tag)
    - result: true
    - src: ./LICENSE
    - dst: licenses/git-wire-1.5.0-LICENSE-MIT
    - tag candidates
        - {:hash=>"35a72b6a7cb2e04eea5d6d5dd1856053fb8e7548", :type=>:tag, :name=>"v1.5.0"}
        - {:hash=>"4739f5f6ca635f61fd0d2954c3391a135fd265db", :type=>:branch, :name=>"main"}
    - attempts
        - tag: v1.5.0 (tag)
        - result: true
        - src: ./LICENSE
        - dst: licenses/git-wire-1.5.0-LICENSE-MIT
        - candidates
            - {:file=>"./LICENSE", :score=>-9902}
    ```

4. Exit with code `0` on success or `1` on failure

---

## 🧩 Exit Codes

| Code | Meaning |
|------|---------|
| **0** | License download succeeded |
| **1** | Failure (invalid license type, download error, etc.) |

These exit codes make the tool suitable for CI/CD pipelines.

---

## 🛠 CLI Implementation Overview

The CLI performs the following steps:

1. Parse command‑line options using `optparse`  
2. Validate that all required options are provided  
3. Convert the license type string into an internal enum  
4. Call:

   ```ruby
   LicenseDownloader.download(url, name, version, type, out_dir)
   ```

5. Output a report using:

   ```ruby
   LicenseDownloader.report($stdout, result)
   ```

6. Exit with `0` or `1` depending on the result

## Use as a library 

This tool can be used as a library.

When you require `license-downloader` in your script, you can use 2 methods mentioned above.

Where `type` is defined in `LicenseDownloader::License::Type`
which is just a list of license file names to search,
customized list is also acceptable.

---

## 📄 License

MIT License

