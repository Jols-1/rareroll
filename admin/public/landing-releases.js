async function showDownloads() {
    const target = document.querySelector('#public-downloads');
    if (!target) return;
    try {
        const response = await fetch('/downloads.php');
        if (!response.ok) return;
        const {releases} = await response.json();
        if (!Array.isArray(releases) || !releases.length) return;
        target.replaceChildren();
        for (const release of releases) {
            if (!/^https:\/\/github\.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+\/releases\/download\/[A-Za-z0-9_.+-]+\/[A-Za-z0-9_.+-]+\.apk$/.test(release.url)) continue;
            const article = document.createElement('article');
            const link = document.createElement('a');
            link.href = release.url; link.className = 'cta'; link.rel = 'noopener';
            link.textContent = `Download Android ${release.version} +${release.build}`;
            const details = document.createElement('p');
            details.textContent = `Android API ${release.minSdk}+ · ${release.bytes} bytes`;
            const checksum = document.createElement('code');
            checksum.textContent = `SHA-256: ${release.sha256}`;
            const notes = document.createElement('p'); notes.textContent = release.notes;
            article.append(link, details, checksum, notes); target.append(article);
        }
    } catch { /* The static landing remains usable while release metadata is unavailable. */ }
}
showDownloads();
