package org.openmrs.module.rwandapharmacymanagement.fragment.controller.common;

import org.openmrs.module.rwandapharmacymanagement.web.support.PharmacyNavigation;
import org.openmrs.ui.framework.fragment.FragmentModel;

import javax.servlet.http.HttpServletRequest;

/**
 * Left navigation shown on every page that uses the module's simplePage decorator.
 */
public class PharmacyNavFragmentController {

    public void controller(FragmentModel model, HttpServletRequest request) {
        model.addAttribute("sections", PharmacyNavigation.forCurrentUser(request.getSession()));
    }
}
