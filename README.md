# vimeo2freedom

Download every one of your Vimeo videos to your own computer, starting from the CSV export Vimeo gives you.

You paste the download links from Vimeo's CSV into a file called `sources.csv`, one URL per line, then run `download.sh`. It downloads every link **one at a time** into the same folder, showing progress for each file and a summary at the end.

## 1. Get your CSV from Vimeo

Vimeo does not offer a "download everything" button. Instead, its support team can send you a **CSV file of your video metadata** (titles, URLs, file sizes and so on). Contact Vimeo support from your account and ask for a CSV of all your videos **including the direct file download links**.

When the file arrives, check that it contains links like this one:

```
https://player.vimeo.com/progressive_redirect/download/123456789/container/.../my_video.mp4?expires=...&signature=...
```

> ⏳ **These links expire.** Each one carries an `expires=` time and a signature. Run the download soon after you receive the CSV. If downloads start failing with a `403` error, ask Vimeo for a fresh export.

## 2. Set up

You need `bash` and `curl`, which are already installed on macOS and almost every Linux system. On Windows, use WSL or Git Bash.

```bash
git clone https://github.com/himonides/vimeo2freedom.git
cd vimeo2freedom
chmod +x download.sh extract_urls.sh
```

The videos are saved **in this folder**, so clone it onto a drive with enough free space for your whole library.

## 3. Create `sources.csv`

`sources.csv` must contain **one URL per line**, pasted from the column of the Vimeo CSV that holds the download links:

1. Open the CSV Vimeo sent you in Excel, Numbers, Google Sheets or any spreadsheet app.
2. Find the column with the download links (they look like the example in step 1) and copy all of its cells, **without the header**.
3. Paste them into a plain text editor (TextEdit in plain-text mode, Notepad, VS Code…).
4. Save the file as `sources.csv` in the `vimeo2freedom` folder, next to `download.sh`.

The result should look like this:

```
https://player.vimeo.com/progressive_redirect/download/111111111/container/.../first_video.mp4?expires=...&signature=...
https://player.vimeo.com/progressive_redirect/download/222222222/container/.../second_video.mp4?expires=...&signature=...
https://player.vimeo.com/progressive_redirect/download/333333333/container/.../third_video.mp4?expires=...&signature=...
```

<details>
<summary>Optional shortcut: build <code>sources.csv</code> automatically</summary>

Instead of copying and pasting, you can put Vimeo's CSV in the folder and run:

```bash
./extract_urls.sh vimeo_export.csv                   # finds the Vimeo download links automatically
./extract_urls.sh vimeo_export.csv "Column header"   # or reads a specific column (needs python3)
```

If the column name is wrong, the script lists the columns that are available.
</details>

## 4. Download everything

```bash
./download.sh
```

For each video you'll see its position in the list, its name, a progress bar, and the size and time taken:

```
[2/4] b147_abdullatifkhan_7897_bairagi.mp4
  Source: https://player.vimeo.com/progressive_redirect/download/.../b147_abdullatifkhan_7897_bairagi.mp4
######################################################################## 100.0%
  Done: 412.7 MB in 00h 01m 38s
```

When it finishes, it prints a summary:

```
 All downloads finished in 00h 07m 12s
   Succeeded: 4
   Skipped:   0 (already present)
   Failed:    0
```

### How it behaves

- **One download at a time.** Each download starts only after the previous one has finished, which is gentle on your connection and on Vimeo.
- **Safe to stop and re-run.** Each file is saved as `name.part` and renamed only once it's complete. Finished files are skipped on the next run, so you can press `Ctrl+C` at any point and run the script again later.
- **Retries.** Each failed download is retried 3 times before the script moves on. Failed files are listed in the summary, and the script then exits with a non-zero status.
- **File names** come from the end of each link, without the `?expires=…` part.
- **Tolerant input.** Blank lines and lines starting with `#` are ignored, Windows line endings are fine, and a link missing its first letter (`ttps://`) is repaired.

## Troubleshooting

| Problem | Likely cause |
|---|---|
| `403` errors | The links have expired. Request a new export from Vimeo. |
| Downloaded files are tiny web pages, not videos | You copied the video page links (`vimeo.com/123…`) instead of the direct download links. Copy the other column, or ask Vimeo for the download links. |
| `sources.csv not found` | `sources.csv` must be in the same folder as `download.sh`. |
| Running out of disk space | Move the folder to a bigger drive and run `./download.sh` again. Completed files are kept. |

## Disclaimer

This is an unofficial tool and is not affiliated with Vimeo. Use it only for videos you own or have the right to download.
