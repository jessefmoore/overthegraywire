#!/usr/bin/env bash
# LEVEL 09 -> 10 : Triage hosted web content with grep
# Teaches: a box that hosts a website is hosting DATA — recursively search the
#          webroot for the secret buried in it. Lab 02, Module 4.2.

WEBROOT=/var/www/html
mkdir -p "$WEBROOT/assets" "$WEBROOT/blog" "$WEBROOT/uploads"

cat > "$WEBROOT/index.html" <<'EOF'
<!doctype html><title>Pokepals Intranet</title>
<h1>Pokepals Intranet</h1><p>Internal only. Do not expose to the range.</p>
EOF
cat > "$WEBROOT/blog/2024-recap.html" <<'EOF'
<article><h2>Year in review</h2><p>Great year defending the domain.</p></article>
EOF
cat > "$WEBROOT/assets/site.css" <<'EOF'
body{font-family:sans-serif;margin:2rem}h1{color:#3b5}
EOF
# The secret is committed into a config file left in the webroot by mistake.
cat > "$WEBROOT/uploads/db_config.inc.php.bak" <<EOF
<?php
// LEFTOVER BACKUP — should never have shipped.
\$DB_USER = 'graywire10';
\$DB_PASS = '${NEXT_PASS}';
?>
EOF
chmod -R 0755 "$WEBROOT"

goal "GOAL: This box hosts a website. Somewhere in the webroot a secret was
committed by mistake. Recursively search the site files and recover the
password for ${NEXT_USER} — the final level.

  ls -la /var/www/html
  grep -rin 'pass' /var/www/html 2>/dev/null

Skill: web content triage + recursive grep (Lab 02, Module 4.2)."
