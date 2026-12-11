// Escapes text before inserting it into HTML
function escapeHtml(value) {
    const div = document.createElement('div');
    div.textContent = value == null ? '' : String(value);
    return div.innerHTML.replace(/"/g, '&quot;');
}

function formatPeso(amount) {
    return '₱' + Number(amount).toLocaleString('en-PH', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

function showToast(message, type) {
    const existing = document.querySelector('.toast-notification');
    if (existing) existing.remove();

    const icon = type === 'error' ? 'bi-x-circle-fill' : 'bi-check-circle-fill';
    const toast = document.createElement('div');
    toast.className = 'toast-notification' + (type === 'error' ? ' error' : '');
    toast.innerHTML = '<i class="bi ' + icon + ' toast-icon ' + (type === 'error' ? 'error' : 'success') + '"></i>'
                    + '<span class="toast-message">' + message + '</span>';
    document.body.appendChild(toast);

    setTimeout(() => {
        toast.classList.add('hide');
        setTimeout(() => toast.remove(), 400);
    }, 5000);
}

// Filters a table's rows by the text typed in a search box (case-insensitive,
// matches anything shown in the row). Shows a "no results" row when nothing matches.
function setupTableSearch(inputId, tbodyId) {
    const input = document.getElementById(inputId);
    const tbody = document.getElementById(tbodyId);
    if (!input || !tbody) return;

    // The "No products found" style row is not a data row
    const dataRows = () => [...tbody.rows].filter(r => !r.classList.contains('no-search-match') && !r.querySelector('td[colspan]'));
    const first = dataRows()[0];
    if (!first) return;

    const noMatch = tbody.insertRow();
    noMatch.className = 'no-search-match';
    noMatch.style.display = 'none';
    noMatch.innerHTML = '<td colspan="' + first.cells.length + '" class="text-center py-4 text-muted">No results match your search.</td>';

    input.addEventListener('input', function () {
        const term = input.value.trim().toLowerCase();
        let visible = 0;
        dataRows().forEach(row => {
            const show = row.textContent.toLowerCase().includes(term);
            row.style.display = show ? '' : 'none';
            if (show) visible++;
        });
        noMatch.style.display = visible === 0 ? '' : 'none';
    });
}
