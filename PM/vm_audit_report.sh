#!/bin/bash
# ===============================================================
# 🔰 Proxmox VM Health & System Audit Report 🔰
# Author : Mr.amablex
# Purpose: Collect system info & health status from multiple VMs
# Output : HTML report with colorful tables
# ===============================================================

# Output file
DATE=$(date +"%Y-%m-%d_%H-%M")
OUTFILE="/root/reports/vm_audit_$DATE.html"

mkdir -p /root/reports

# HTML Header
cat <<'EOF' > "$OUTFILE"
<html>
<head>
<title>Proxmox VM Audit Report</title>
<style>
body { font-family: 'Segoe UI', Arial; background-color: #0f172a; color: #e2e8f0; padding: 20px; }
h1 { color: #38bdf8; text-align: center; }
table { width: 100%; border-collapse: collapse; margin: 20px 0; }
th, td { border: 1px solid #475569; padding: 8px; text-align: left; }
th { background-color: #1e293b; color: #38bdf8; }
tr:nth-child(even) { background-color: #1e293b; }
.status-ok { color: #22c55e; font-weight: bold; }
.status-bad { color: #ef4444; font-weight: bold; }
.remark { font-style: italic; color: #94a3b8; }
.section-title { background-color: #0f766e; color: #fff; font-weight: bold; padding: 5px; text-align: center; }
</style>
</head>
<body>
<h1>🔰 Proxmox VM System Audit Report 🔰</h1>
EOF

read -p "Masukkan VM ID awal: " START
read -p "Masukkan VM ID akhir: " END

for (( id=$START; id<=$END; id++ )); do
    VMNAME=$(qm config $id 2>/dev/null | grep '^name:' | awk '{print $2}')
    STATUS=$(qm status $id 2>/dev/null | awk '{print $2}')

    echo "<h2 class='section-title'>🖥️ VM ID: $id — $VMNAME</h2>" >> "$OUTFILE"

    if [[ "$STATUS" != "running" ]]; then
        echo "<p class='status-bad'>VM tidak aktif. Lewati pengumpulan data.</p>" >> "$OUTFILE"
        continue
    fi

    # Jalankan perintah dalam VM
    exec_cmd="qm guest exec $id -- bash -c"

    # 1. General Information
    DATE_TIME=$($exec_cmd "date" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    HOSTNAME=$($exec_cmd "hostname" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    OSREL=$($exec_cmd "cat /etc/os-release | grep PRETTY_NAME" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    KERNEL=$($exec_cmd "uname -r" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    GATEWAY=$($exec_cmd "ip route | grep default | awk '{print \$3}'" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    DNS=$($exec_cmd "grep nameserver /etc/resolv.conf | awk '{print \$2}' | paste -sd ',' -" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)

    echo "<table>
    <tr><th colspan=2>General Information</th></tr>
    <tr><td>Date & Time</td><td>$DATE_TIME</td></tr>
    <tr><td>Hostname</td><td>$HOSTNAME</td></tr>
    <tr><td>OS Release</td><td>$OSREL</td></tr>
    <tr><td>Kernel Version</td><td>$KERNEL</td></tr>
    <tr><td>Gateway</td><td>$GATEWAY</td></tr>
    <tr><td>DNS</td><td>$DNS</td></tr>
    </table>" >> "$OUTFILE"

    # 2. Hardware
    MODEL=$($exec_cmd "lscpu | grep 'Model name'" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    PRODUCT=$($exec_cmd "dmidecode -s system-product-name" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table>
    <tr><th colspan=2>Hardware Information</th></tr>
    <tr><td>Model Name</td><td>$MODEL</td></tr>
    <tr><td>Product Name</td><td>$PRODUCT</td></tr>
    </table>" >> "$OUTFILE"

    # 3. Uptime
    UPTIME=$($exec_cmd "uptime -p" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    LOAD=$($exec_cmd "uptime | awk -F'load average:' '{print \$2}'" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table>
    <tr><th colspan=3>Uptime & Load Average</th></tr>
    <tr><td>Result</td><td>$UPTIME (Load: $LOAD)</td><td class='status-ok'>OK</td></tr>
    </table>" >> "$OUTFILE"

    # 4. Time & Date Sync
    TIMESYNC=$($exec_cmd "timedatectl status | grep 'synchronized'" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table>
    <tr><th colspan=3>Time and Date Sync</th></tr>
    <tr><td>Result</td><td>$TIMESYNC</td><td class='status-ok'>OK</td></tr>
    </table>" >> "$OUTFILE"

    # 5. Disk & Mountpoint
    DISK=$($exec_cmd "df -hT | grep -v tmpfs" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table>
    <tr><th colspan=4>Disk & Mountpoint</th></tr>
    <tr><td colspan=4><pre>$DISK</pre></td></tr>
    </table>" >> "$OUTFILE"

    # 6. Top Process
    TOPPROC=$($exec_cmd "ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>Top Processes</th></tr><tr><td><pre>$TOPPROC</pre></td></tr></table>" >> "$OUTFILE"

    # 7. Memory
    MEM=$($exec_cmd "free -h" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>Memory Usage</th></tr><tr><td><pre>$MEM</pre></td></tr></table>" >> "$OUTFILE"

    # 8. CPU
    CPU=$($exec_cmd "mpstat 1 1 | tail -1" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>CPU Usage</th></tr><tr><td><pre>$CPU</pre></td></tr></table>" >> "$OUTFILE"

    # 9. Multipath
    MULTI=$($exec_cmd "multipath -ll 2>/dev/null" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>Multipath</th></tr><tr><td><pre>${MULTI:-Tidak ada multipath terdeteksi}</pre></td></tr></table>" >> "$OUTFILE"

    # 10. SELinux
    SELINUX=$($exec_cmd "getenforce" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>SELinux Status</th></tr><tr><td>$SELINUX</td></tr></table>" >> "$OUTFILE"

    # 11. Error log
    ERRLOG=$($exec_cmd "journalctl -p 3 -n 5" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>Error Logs</th></tr><tr><td><pre>${ERRLOG:-Tidak ada error terbaru}</pre></td></tr></table>" >> "$OUTFILE"

    # 12. Log kill memory
    OOM=$($exec_cmd "dmesg | grep -i 'killed process' | tail -n 5" | grep -oP '(?<=\"out-text\":\s?\")[^\"]+' 2>/dev/null)
    echo "<table><tr><th>Log Kill Memory</th></tr><tr><td><pre>${OOM:-Tidak ada log OOM}</pre></td></tr></table>" >> "$OUTFILE"

done

echo "<hr><p style='text-align:center;color:#94a3b8;'>✅ Report generated on $(date)<br>— Security Report by Mr.amablex —</p></body></html>" >> "$OUTFILE"

echo -e "\n✅ Laporan berhasil dibuat: ${OUTFILE}"
echo -e "Buka di browser: file://$OUTFILE\n"

