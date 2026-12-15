package org.openmrs.module.rwandapharmacymanagement.util;

import java.math.BigDecimal;
import java.util.Locale;

/**
 * Prescriptions save dosing instructions as "Dose: 1; Route: Oral; Frequency: ...; Duration: ...; free text".
 * The dose, route, frequency and duration are also stored as structured fields on the order, so screens show
 * those fields and only the prescriber's own words from the instructions.
 */
public final class DosingInstructionsSupport {

    private DosingInstructionsSupport() {
    }

    /**
     * The prescriber's own instructions, without the generated dose, route, frequency and duration parts.
     */
    public static String freeText(String instructions) {
        String value = instructions == null ? "" : instructions.trim();
        if (value.isEmpty()) {
            return "";
        }
        StringBuilder builder = new StringBuilder();
        for (String part : value.split("\\s*;\\s*")) {
            String cleanPart = part == null ? "" : part.trim();
            if (cleanPart.isEmpty() || isGeneratedPart(cleanPart)) {
                continue;
            }
            if (builder.length() > 0) {
                builder.append("; ");
            }
            builder.append(cleanPart);
        }
        return builder.toString();
    }

    /**
     * A dose without trailing zeros, e.g. 1.0 becomes "1" and 0.50 becomes "0.5".
     */
    public static String formatDose(Double dose) {
        if (dose == null) {
            return "";
        }
        return new BigDecimal(dose.toString()).stripTrailingZeros().toPlainString();
    }

    private static boolean isGeneratedPart(String part) {
        String normalized = part.toLowerCase(Locale.ENGLISH);
        return normalized.startsWith("dose:")
                || normalized.startsWith("route:")
                || normalized.startsWith("frequency:")
                || normalized.startsWith("duration:");
    }
}
