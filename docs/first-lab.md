# First lab · Run and inspect a local web server

In this exercise you’ll run the SCOIFA website on your computer, check
which address the server listens on and diagnose a broken URL. You need
a Linux terminal with Git, Python 3, curl and `ss` (from iproute2). WSL
works for the terminal commands. Use a directory where you can create a clone.

## Start the site

```sh
git clone https://github.com/scoifa/website.git
cd website
python3 -m http.server 8080 --bind 127.0.0.1 --directory public
```

Leave the server running in this terminal. In a second terminal in the
same environment, check its listening socket and ask for the guide.

```sh
ss -ltn 'sport = :8080'
curl --head http://127.0.0.1:8080/publish/
```

Look for `127.0.0.1:8080` in the local address column and `200 OK`
in the response. The server is listening on the loopback interface,
so you can test it locally and leave the campus network out of the
exercise. If the port is already in use, choose a free port and use it
in the server, `ss` and `curl` commands.

## Find a broken URL

```sh
curl --head http://127.0.0.1:8080/public/publish/
```

The server should respond with `404 File not found`. The server’s
document root is already `public/`. Match `/publish/` to
`public/publish/index.html` in the clone and read the request log in the
first terminal. If a site change breaks a link, use the URL, server root,
and HTTP status to work out which file the browser tried to fetch.

## Change a page and check your work

Open another terminal in the website checkout and make a small text edit
to `public/publish/index.html`. Reload the guide in your browser or
inspect the response with `curl http://127.0.0.1:8080/publish/`.

```sh
git diff -- public/publish/index.html
python3 scripts/check_site.py
```

The diff shows what you changed. The checker verifies local links and
assets under the real deployment path. Press Ctrl+C in the server
terminal and repeat `ss -ltn 'sport = :8080'` to verify that your listener
has closed.

For an infrastructure exercise, continue with the [NixOS VM lab](nixos-lab.md)
or [encrypted backup and restore drill](backups.md#rehearse-without-a-device).
If you found a useful site fix, use the
[contribution guide](https://github.com/scoifa/.github/blob/HEAD/CONTRIBUTING.md)
to propose it.
