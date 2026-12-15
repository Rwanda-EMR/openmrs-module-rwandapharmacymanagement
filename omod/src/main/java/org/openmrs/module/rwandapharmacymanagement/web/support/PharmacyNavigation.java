package org.openmrs.module.rwandapharmacymanagement.web.support;

import org.openmrs.api.context.Context;

import javax.servlet.http.HttpSession;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Predicate;

/**
 * The module's left navigation: which pages exist, who may see them, and how many items wait in each queue.
 */
public final class PharmacyNavigation {

    private static final String TRANSFER_STOCK = "Task: rwandapharmacymanagement.transferStock";
    private static final String APPROVE_MAIN_TO_DISPENSING = "Task: rwandapharmacymanagement.approveMainToDispensingTransfer";
    private static final String ADJUST_STOCK = "Task: rwandapharmacymanagement.adjustStock";
    private static final String DEPARTMENT_STORE = "Task: rwandapharmacymanagement.departmentStore";
    private static final String SUBMIT_SUPPLIER_ORDERS = "Task: rwandapharmacymanagement.submitSupplierOrders";
    private static final String APPROVE_PURCHASE_ORDERS = "Task: rwandapharmacymanagement.approvePurchaseOrders";
    private static final String MANAGE_SETTINGS = "Task: rwandapharmacymanagement.manageSettings";

    private static final String MAIN_ONLY = NavigationVisibilitySupport.SCOPE_MAIN_ONLY;
    private static final String DISPENSING_ONLY = NavigationVisibilitySupport.SCOPE_DISPENSING_ONLY;
    private static final String PHARMACY_ANY = NavigationVisibilitySupport.SCOPE_PHARMACY_ANY;

    /** Pages whose waiting-item count is shown as a badge. */
    static final Set<String> MONITORED_PATHS = Collections.unmodifiableSet(new HashSet<String>(Arrays.asList(
            "queue/patientQueue", "pharmacyorder/queue", "lab/queue", "pharmacyorder/approve", "department/finance",
            "department/dispense", "purchaseorder/management", "alerts/dashboard")));

    private static final List<SectionDef> SECTIONS = Arrays.asList(
            section("Overview",
                    link("index", "Dashboard")),
            section("Dispensing",
                    link("queue/patientQueue", "Patient queue"),
                    link("dispense/history", "Dispensing history"),
                    link("pharmacyorder/queue", "Pharmacy item request queue"),
                    link("pharmacyorder/history", "Pharmacy item request history")
                            .anyPrivilege(TRANSFER_STOCK, APPROVE_MAIN_TO_DISPENSING),
                    link("lab/queue", "Lab dispensing queue"),
                    link("lab/history", "Lab dispensing history")),
            section("Stock")
                    .group("Stores",
                            link("inventory/mainStore", "Main pharmacy").scope(MAIN_ONLY),
                            link("inventory/dispensingStore", "Dispensing pharmacies").scope(DISPENSING_ONLY),
                            link("inventory/valuation", "Stock valuation"),
                            link("admin/reconciliation", "Reconciliation").anyPrivilege(ADJUST_STOCK).scope(PHARMACY_ANY),
                            link("admin/expiryControl", "Batch expiry control").anyPrivilege(ADJUST_STOCK).scope(MAIN_ONLY),
                            link("admin/itemVisibility", "Item visibility control").anyPrivilege(ADJUST_STOCK).scope(MAIN_ONLY))
                    .group("Transfers",
                            link("pharmacyorder/approve", "Pharmacy transfer approval")
                                    .anyPrivilege(TRANSFER_STOCK, APPROVE_MAIN_TO_DISPENSING).scope(PHARMACY_ANY),
                            link("transfer/mainToDispensing", "Main to dispensing")
                                    .anyPrivilege(TRANSFER_STOCK, APPROVE_MAIN_TO_DISPENSING).scope(PHARMACY_ANY),
                            link("transfer/returnToMain", "Return to main pharmacy").anyPrivilege(TRANSFER_STOCK).scope(PHARMACY_ANY),
                            link("transfer/interPharmacy", "Dispensing to dispensing").scope(DISPENSING_ONLY))
                    .group("Department Requests",
                            link("department/store", "Department store workspace").anyPrivilege(DEPARTMENT_STORE),
                            link("department/returnQueue", "Department Return Queue").anyPrivilege(TRANSFER_STOCK),
                            link("department/request", "Department bulk request"),
                            link("department/finance", "Department finance approval"),
                            link("department/financeHistory", "Department finance history"),
                            link("department/dispense", "Department pharmacy dispense"),
                            link("department/issue", "Department stock issue"))
                    .group("Receipts",
                            link("inventory/receiptHistory", "Receipt history")),
            section("Supplier",
                    link("supplier/settings", "Configuration").scope(MAIN_ONLY),
                    link("purchaseorder/management", "Purchase orders")
                            .anyPrivilege(SUBMIT_SUPPLIER_ORDERS, APPROVE_PURCHASE_ORDERS).scope(MAIN_ONLY),
                    link("supplier/productSync", "Product sync").scope(MAIN_ONLY),
                    link("supplier/priceHistory", "Price history").scope(MAIN_ONLY),
                    link("supplier/deliveryReceive", "Receive delivery").scope(MAIN_ONLY)),
            section("Master Data",
                    link("item/list", "Items"),
                    link("location/list", "Locations"),
                    link("admin/settings", "Settings")),
            section("Control",
                    link("alerts/dashboard", "Alerts"),
                    link("admin/patientQueueCleanup", "Patient queue cleanup").anyPrivilege(MANAGE_SETTINGS),
                    link("admin/linkBill", "Link prescription bills"),
                    link("admin/missingBillingMappings", "Missing billing mappings").anyPrivilege(MANAGE_SETTINGS),
                    link("admin/itemRenames", "Item renames").anyPrivilege(MANAGE_SETTINGS),
                    link("safety/rules", "Safety rules"),
                    link("integration/pendingHie", "Pending HIE queue"),
                    link("integration/mmiDeliveries", "MMI deliveries"),
                    link("integration/logs", "Integration logs")),
            section("Reports",
                    link("report/pharmacyStock", "Individual pharmacy report"),
                    link("report/overallStock", "Overall hospital stock report").scope(MAIN_ONLY),
                    link("report/inventoryMovement", "Inventory movement report"),
                    link("report/writeOffDisposalReport", "Write-off and disposal report").scope(MAIN_ONLY),
                    link("report/dispensingReport", "Dispensing report"),
                    link("report/patientRequestReport", "Patient request report"),
                    link("report/paymentExceptionReport", "Payment exception report"),
                    link("report/notBillableItemsReport", "Not billable items report"),
                    link("report/itemMovement", "Item movement report"),
                    link("report/purchaseOrderReconciliationReport", "Purchase order reconciliation report").scope(MAIN_ONLY)));

    private PharmacyNavigation() {
    }

    /**
     * Navigation for the logged-in user at their current session location.
     */
    public static List<NavSection> forCurrentUser(HttpSession session) {
        return build(new Predicate<String>() {
            @Override
            public boolean test(String privilege) {
                return Context.hasPrivilege(privilege);
            }
        }, new Predicate<String>() {
            @Override
            public boolean test(String scope) {
                return NavigationVisibilitySupport.isVisible(scope);
            }
        }, QueueNotificationSupport.counts(session));
    }

    /**
     * Builds the navigation, leaving out links the user may not see and sections or groups left empty.
     */
    static List<NavSection> build(Predicate<String> hasPrivilege, Predicate<String> isScopeVisible,
                                  Map<String, Integer> queueCounts) {
        List<NavSection> sections = new ArrayList<NavSection>();
        for (SectionDef sectionDef : SECTIONS) {
            List<NavGroup> groups = new ArrayList<NavGroup>();
            for (GroupDef groupDef : sectionDef.groups) {
                List<NavLink> groupLinks = visibleLinks(groupDef.links, hasPrivilege, isScopeVisible, queueCounts);
                if (!groupLinks.isEmpty()) {
                    groups.add(new NavGroup(groupDef.title, groupLinks));
                }
            }
            List<NavLink> links = visibleLinks(sectionDef.links, hasPrivilege, isScopeVisible, queueCounts);
            if (!groups.isEmpty() || !links.isEmpty()) {
                sections.add(new NavSection(sectionDef.title, groups, links));
            }
        }
        return sections;
    }

    private static List<NavLink> visibleLinks(List<LinkDef> linkDefs, Predicate<String> hasPrivilege,
                                              Predicate<String> isScopeVisible, Map<String, Integer> queueCounts) {
        List<NavLink> links = new ArrayList<NavLink>();
        for (LinkDef linkDef : linkDefs) {
            if (!linkDef.isVisible(hasPrivilege, isScopeVisible)) {
                continue;
            }
            Integer count = MONITORED_PATHS.contains(linkDef.path) && queueCounts != null ? queueCounts.get(linkDef.path) : null;
            links.add(new NavLink(linkDef.path, linkDef.label, count == null ? 0 : count.intValue()));
        }
        return links;
    }

    private static SectionDef section(String title, LinkDef... links) {
        return new SectionDef(title, Arrays.asList(links));
    }

    private static LinkDef link(String path, String label) {
        return new LinkDef(path, label);
    }

    private static int total(List<NavLink> links) {
        int total = 0;
        for (NavLink link : links) {
            total += link.getCount();
        }
        return total;
    }

    private static final class SectionDef {

        private final String title;
        private final List<LinkDef> links;
        private final List<GroupDef> groups = new ArrayList<GroupDef>();

        private SectionDef(String title, List<LinkDef> links) {
            this.title = title;
            this.links = links;
        }

        private SectionDef group(String groupTitle, LinkDef... groupLinks) {
            groups.add(new GroupDef(groupTitle, Arrays.asList(groupLinks)));
            return this;
        }
    }

    private static final class GroupDef {

        private final String title;
        private final List<LinkDef> links;

        private GroupDef(String title, List<LinkDef> links) {
            this.title = title;
            this.links = links;
        }
    }

    private static final class LinkDef {

        private final String path;
        private final String label;
        private List<String> privileges = Collections.emptyList();
        private String scope;

        private LinkDef(String path, String label) {
            this.path = path;
            this.label = label;
        }

        /** The user needs at least one of these privileges. */
        private LinkDef anyPrivilege(String... required) {
            this.privileges = Arrays.asList(required);
            return this;
        }

        private LinkDef scope(String requiredScope) {
            this.scope = requiredScope;
            return this;
        }

        private boolean isVisible(Predicate<String> hasPrivilege, Predicate<String> isScopeVisible) {
            if (scope != null && !isScopeVisible.test(scope)) {
                return false;
            }
            if (privileges.isEmpty()) {
                return true;
            }
            for (String privilege : privileges) {
                if (hasPrivilege.test(privilege)) {
                    return true;
                }
            }
            return false;
        }
    }

    public static final class NavSection {

        private final String title;
        private final List<NavGroup> groups;
        private final List<NavLink> links;

        NavSection(String title, List<NavGroup> groups, List<NavLink> links) {
            this.title = title;
            this.groups = groups;
            this.links = links;
        }

        public String getTitle() {
            return title;
        }

        public List<NavGroup> getGroups() {
            return groups;
        }

        public List<NavLink> getLinks() {
            return links;
        }

        public int getCount() {
            int count = total(links);
            for (NavGroup group : groups) {
                count += group.getCount();
            }
            return count;
        }
    }

    public static final class NavGroup {

        private final String title;
        private final List<NavLink> links;

        NavGroup(String title, List<NavLink> links) {
            this.title = title;
            this.links = links;
        }

        public String getTitle() {
            return title;
        }

        public List<NavLink> getLinks() {
            return links;
        }

        public int getCount() {
            return total(links);
        }
    }

    public static final class NavLink {

        private final String path;
        private final String label;
        private final int count;

        NavLink(String path, String label, int count) {
            this.path = path;
            this.label = label;
            this.count = count;
        }

        public String getPath() {
            return path;
        }

        public String getLabel() {
            return label;
        }

        public int getCount() {
            return count;
        }
    }
}
