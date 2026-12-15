<%
    // Wraps module pages in the standard RefApp page (header, breadcrumbs, emr utilities) and adds the
    // pharmacy navigation. Pages may pass pageTitle; otherwise the title comes from the active nav link.
    def pageTitle = config.pageTitle
    def pharmacyLink = ui.pageLink("rwandapharmacymanagement", "index")

    ui.decorateWith("appui", "standardEmrPage", [ title: pageTitle ?: ui.message("rwandapharmacymanagement.title") ])
    ui.includeFragment("rwandapharmacymanagement", "common/openmrsCalendar")
    ui.includeCss("rwandapharmacymanagement", "rpm.css")
    ui.includeJavascript("rwandapharmacymanagement", "rpm-page.js")
%>
<script type="text/javascript">
    var breadcrumbs = [
        { icon: "icon-home", link: '/' + OPENMRS_CONTEXT_PATH + '/index.htm' },
        { label: "Pharmacy", link: "${ ui.escapeJs(pharmacyLink) }" }
        <% if (pageTitle) { %>, { label: "${ ui.escapeJs(pageTitle) }" }<% } %>
    ];
    breadcrumbs.rpmNeedsPageLabel = ${ pageTitle ? "false" : "true" };
</script>

<div class="rpm-layout">
    ${ ui.includeFragment("rwandapharmacymanagement", "common/pharmacyNav") }
    <main class="rpm-main simple-page-content">
        ${ config.content }
    </main>
</div>
