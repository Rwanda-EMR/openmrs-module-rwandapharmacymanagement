package org.openmrs.module.rwandapharmacymanagement.web.support;

import org.junit.Test;
import org.openmrs.module.rwandapharmacymanagement.web.support.PharmacyNavigation.NavGroup;
import org.openmrs.module.rwandapharmacymanagement.web.support.PharmacyNavigation.NavLink;
import org.openmrs.module.rwandapharmacymanagement.web.support.PharmacyNavigation.NavSection;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Predicate;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

public class PharmacyNavigationTest {

    private static final Predicate<String> ALL = new Predicate<String>() {
        @Override
        public boolean test(String value) {
            return true;
        }
    };

    private static final Predicate<String> NONE = new Predicate<String>() {
        @Override
        public boolean test(String value) {
            return false;
        }
    };

    @Test
    public void build_shouldShowEveryLinkToAUserWithAllPrivilegesAtTheMainPharmacy() {
        List<NavSection> sections = PharmacyNavigation.build(ALL, ALL, Collections.<String, Integer>emptyMap());

        assertEquals(Arrays.asList("Overview", "Dispensing", "Stock", "Supplier", "Master Data", "Control", "Reports"),
                titles(sections));
        assertTrue(paths(sections).contains("inventory/mainStore"));
        assertTrue(paths(sections).contains("admin/itemRenames"));
        assertEquals(4, section(sections, "Stock").getGroups().size());
    }

    @Test
    public void build_shouldHideLinksThatNeedAPrivilegeTheUserLacks() {
        List<NavSection> sections = PharmacyNavigation.build(NONE, ALL, Collections.<String, Integer>emptyMap());
        List<String> paths = paths(sections);

        assertFalse(paths.contains("admin/reconciliation"));
        assertFalse(paths.contains("purchaseorder/management"));
        assertFalse(paths.contains("admin/patientQueueCleanup"));
        assertTrue(paths.contains("item/list"));
    }

    @Test
    public void build_shouldShowALinkWhenTheUserHasAnyOfItsPrivileges() {
        Predicate<String> approverOnly = only("Task: rwandapharmacymanagement.approveMainToDispensingTransfer");

        List<String> paths = paths(PharmacyNavigation.build(approverOnly, ALL, Collections.<String, Integer>emptyMap()));

        assertTrue(paths.contains("pharmacyorder/approve"));
        assertTrue(paths.contains("transfer/mainToDispensing"));
        assertFalse(paths.contains("transfer/returnToMain"));
    }

    @Test
    public void build_shouldHideLinksScopedToAPharmacyTheUserIsNotAt() {
        Predicate<String> dispensingOnly = only(NavigationVisibilitySupport.SCOPE_DISPENSING_ONLY);

        List<NavSection> sections = PharmacyNavigation.build(ALL, dispensingOnly, Collections.<String, Integer>emptyMap());
        List<String> paths = paths(sections);

        assertTrue(paths.contains("inventory/dispensingStore"));
        assertFalse(paths.contains("inventory/mainStore"));
        assertFalse(paths.contains("admin/reconciliation"));
        assertNull("every Supplier link is main-pharmacy only, so the section is dropped", section(sections, "Supplier"));
    }

    @Test
    public void build_shouldCountOnlyMonitoredQueuesAndRollThemUpToGroupsAndSections() {
        Map<String, Integer> counts = new HashMap<String, Integer>();
        counts.put("queue/patientQueue", 3);
        counts.put("pharmacyorder/queue", 2);
        counts.put("pharmacyorder/approve", 5);
        counts.put("dispense/history", 99);

        List<NavSection> sections = PharmacyNavigation.build(ALL, ALL, counts);

        NavSection dispensing = section(sections, "Dispensing");
        assertEquals(5, dispensing.getCount());
        assertEquals(0, link(dispensing.getLinks(), "dispense/history").getCount());

        NavSection stock = section(sections, "Stock");
        assertEquals(5, stock.getCount());
        assertEquals(5, group(stock, "Transfers").getCount());
        assertEquals(0, group(stock, "Stores").getCount());
    }

    private static Predicate<String> only(String... allowed) {
        final Set<String> allowedSet = new HashSet<String>(Arrays.asList(allowed));
        return new Predicate<String>() {
            @Override
            public boolean test(String value) {
                return allowedSet.contains(value);
            }
        };
    }

    private static List<String> titles(List<NavSection> sections) {
        List<String> titles = new ArrayList<String>();
        for (NavSection section : sections) {
            titles.add(section.getTitle());
        }
        return titles;
    }

    private static List<String> paths(List<NavSection> sections) {
        List<String> paths = new ArrayList<String>();
        for (NavSection section : sections) {
            for (NavGroup group : section.getGroups()) {
                for (NavLink link : group.getLinks()) {
                    paths.add(link.getPath());
                }
            }
            for (NavLink link : section.getLinks()) {
                paths.add(link.getPath());
            }
        }
        return paths;
    }

    private static NavSection section(List<NavSection> sections, String title) {
        for (NavSection section : sections) {
            if (section.getTitle().equals(title)) {
                return section;
            }
        }
        return null;
    }

    private static NavGroup group(NavSection section, String title) {
        for (NavGroup group : section.getGroups()) {
            if (group.getTitle().equals(title)) {
                return group;
            }
        }
        return null;
    }

    private static NavLink link(List<NavLink> links, String path) {
        for (NavLink link : links) {
            if (link.getPath().equals(path)) {
                return link;
            }
        }
        return null;
    }
}
