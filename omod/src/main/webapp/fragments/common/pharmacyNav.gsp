<nav class="rpm-nav" aria-label="Pharmacy">
    <a class="rpm-nav-header" href="${ ui.pageLink("rwandapharmacymanagement", "index") }">
        <i class="icon-medkit"></i> Pharmacy
    </a>
    <% sections.each { section -> %>
    <div class="rpm-nav-section">
        <button type="button" class="rpm-nav-section-toggle" aria-expanded="false">
            <span class="rpm-nav-toggle-label">
                <span class="rpm-nav-section-title">${ ui.escapeHtml(section.title) }</span>
                <% if (section.count > 0) { %><span class="rpm-nav-badge">${ section.count }</span><% } %>
            </span>
            <i class="icon-chevron-right rpm-nav-caret"></i>
        </button>
        <div class="rpm-nav-section-links">
            <% section.groups.each { group -> %>
            <div class="rpm-nav-group">
                <button type="button" class="rpm-nav-group-toggle" aria-expanded="false">
                    <span class="rpm-nav-toggle-label">
                        <span class="rpm-nav-group-title">${ ui.escapeHtml(group.title) }</span>
                        <% if (group.count > 0) { %><span class="rpm-nav-badge">${ group.count }</span><% } %>
                    </span>
                    <i class="icon-chevron-right rpm-nav-caret"></i>
                </button>
                <div class="rpm-nav-group-links">
                    <% group.links.each { link -> %>
                    <a class="rpm-nav-link" href="${ ui.pageLink("rwandapharmacymanagement", link.path) }">
                        <span>${ ui.escapeHtml(link.label) }</span>
                        <% if (link.count > 0) { %><span class="rpm-nav-badge">${ link.count }</span><% } %>
                    </a>
                    <% } %>
                </div>
            </div>
            <% } %>
            <% section.links.each { link -> %>
            <a class="rpm-nav-link" href="${ ui.pageLink("rwandapharmacymanagement", link.path) }">
                <span>${ ui.escapeHtml(link.label) }</span>
                <% if (link.count > 0) { %><span class="rpm-nav-badge">${ link.count }</span><% } %>
            </a>
            <% } %>
        </div>
    </div>
    <% } %>
</nav>
