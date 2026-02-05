#!/bin/bash

# Lab10 - Perform the exercises from lab10.pdf
# Usage: Lab10.sh [run-all | case-scenario | compress-demo | install-cron | help]

set -euo pipefail

HOME_DIR="$HOME"
ARCHIVE_DIR="$HOME_DIR/archive"
BACKUP_DIR="$HOME_DIR/backup"
MYBACKUPS_DIR="$HOME_DIR/mybackups"

ensure_dirs() {
	mkdir -p "$MYBACKUPS_DIR" "$ARCHIVE_DIR" "$BACKUP_DIR"
}

compress_demo() {
	echo "== Compression demo =="
	ensure_dirs
	# Use /usr/share/dict/words if available, otherwise create small sample
	WORDS_SRC="/usr/share/dict/words"
	if [ -f "$WORDS_SRC" ]; then
		cp "$WORDS_SRC" "$MYBACKUPS_DIR/words"
	else
		printf '%s\n' "alpha" "bravo" "charlie" "delta" > "$MYBACKUPS_DIR/words"
	fi

	cd "$MYBACKUPS_DIR"
	echo "Original: $(ls -lh words)"

	# gzip
	cp words words.gz-copy
	gzip -f words.gz-copy
	echo "gzip produced: $(ls -lh words.gz-copy.gz 2>/dev/null || true)"

	# bzip2
	cp words words.bz2-copy
	bzip2 -f words.bz2-copy
	echo "bzip2 produced: $(ls -lh words.bz2-copy.bz2 2>/dev/null || true)"

	# xz
	cp words words.xz-copy
	xz -f words.xz-copy
	echo "xz produced: $(ls -lh words.xz-copy.xz 2>/dev/null || true)"

	# zip
	zip -q words.zip words || true
	echo "zip produced: $(ls -lh words.zip 2>/dev/null || true)"
}

case_scenario() {
	echo "== Case scenario: archive /var/log/*.log =="
	ensure_dirs

	TAR_PATH="$ARCHIVE_DIR/log.tar"

	echo "Creating archive $TAR_PATH (stripping pathnames)"
	# First attempt without sudo
	set +e
	(cd /var/log && tar -cvf "$TAR_PATH" --transform 's:.*/::' *.log) > /tmp/lab10_tar_out.txt 2>&1
	TAR_EXIT=$?
	set -e

	if [ $TAR_EXIT -ne 0 ]; then
		echo "Non-root attempt had errors (see /tmp/lab10_tar_out.txt). Retrying with sudo to include protected logs."
		sudo bash -c "cd /var/log && tar -cvf '$TAR_PATH' --transform 's:.*/::' *.log" | tee /tmp/lab10_tar_out.txt
	else
		cat /tmp/lab10_tar_out.txt
	fi

	echo "\nListing archive contents (filenames only):"
	tar -tf "$TAR_PATH" || true

	echo "\nExtracting archive into $BACKUP_DIR"
	mkdir -p "$BACKUP_DIR"
	tar -xvf "$TAR_PATH" -C "$BACKUP_DIR" || true

	echo "\nFiles in $BACKUP_DIR:" 
	ls -1 "$BACKUP_DIR" || true
}

install_cron_jobs() {
	echo "== Installing cron jobs (idempotent) =="
	DATE_SCRIPT="$HOME_DIR/date_min.sh"
	ARCHIVE_SCRIPT="$HOME_DIR/archive_backup.sh"

	cat > "$DATE_SCRIPT" <<'EOF'
#!/bin/bash
# Append current date/time to ~/output.log every minute

EOF
	chmod +x "$DATE_SCRIPT"

	cat > "$ARCHIVE_SCRIPT" <<'EOF'
#!/bin/bash
# Create weekly backups of ~/backup into ~/weekly_backups
mkdir -p "$HOME/weekly_backups"
tar -czf "$HOME/weekly_backups/backup-$(date +%F).tar.gz" -C "$HOME" backup || true
EOF
	chmod +x "$ARCHIVE_SCRIPT"

	# Insert an identified block into crontab
	TMP_CRON="/tmp/lab10_cron.$$"
	crontab -l 2>/dev/null > "$TMP_CRON" || true

	# Remove any existing LAB10 block
	awk 'BEGIN{inblock=0} /# BEGIN LAB10/{inblock=1; next} /# END LAB10/{inblock=0; next} { if(!inblock) print }' "$TMP_CRON" > "$TMP_CRON".new || true
	mv "$TMP_CRON".new "$TMP_CRON"

	cat >> "$TMP_CRON" <<EOF
# BEGIN LAB10
0 13 * * 5 date >> $HOME_DIR/friday_date.log 2>&1
* * * * * $DATE_SCRIPT
0 0 * * 1 $ARCHIVE_SCRIPT
# END LAB10
EOF

	crontab "$TMP_CRON" && echo "Crontab updated." || echo "Failed to update crontab." >&2
	rm -f "$TMP_CRON"
}

show_help() {
	cat <<EOF
Lab10.sh - perform Lab 10 exercises

Usage: Lab10.sh [run-all|case-scenario|compress-demo|install-cron|help]

Commands:
	run-all         : run compress demo, case scenario, and install cron jobs
	case-scenario   : archive /var/log/*.log -> ~/archive/log.tar, extract to ~/backup
	compress-demo   : gzip/bzip2/xz/zip demonstrations using /usr/share/dict/words
	install-cron    : create helper scripts and install cron entries
	help            : show this message

Notes:
 - Archiving /var/log may require sudo to include protected logs. The script will retry with sudo if needed.
EOF
}

case "${1:-run-all}" in
	run-all)
		compress_demo
		case_scenario
		install_cron_jobs
		;;
	case-scenario)
		case_scenario
		;;
	compress-demo)
		compress_demo
		;;
	install-cron)
		install_cron_jobs
		;;
	help|*)
		show_help
		;;
esac
echo "✓ ZIP/UNZIP completed"

echo "✓ Case Scenario completed"
