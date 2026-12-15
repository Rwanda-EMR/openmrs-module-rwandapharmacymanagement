package org.openmrs.module.rwandapharmacymanagement.util;

import org.junit.Assert;
import org.junit.Test;

public class DosingInstructionsSupportTest {

    @Test
    public void freeTextShouldKeepOnlyThePrescribersOwnInstructions() {
        Assert.assertEquals("Take after meals",
                DosingInstructionsSupport.freeText("Dose: 1; Route: Oral; Frequency: THREE A DAY; Duration: 3 Days; Take after meals"));
    }

    @Test
    public void freeTextShouldBeEmptyWhenOnlyGeneratedPartsWereSaved() {
        Assert.assertEquals("", DosingInstructionsSupport.freeText("Dose: 1; Route: Oral; Frequency: THREE A DAY"));
        Assert.assertEquals("", DosingInstructionsSupport.freeText(null));
        Assert.assertEquals("", DosingInstructionsSupport.freeText("  "));
    }

    @Test
    public void freeTextShouldKeepInstructionsTypedWithoutGeneratedParts() {
        Assert.assertEquals("Shake well; keep cold", DosingInstructionsSupport.freeText("Shake well ;keep cold"));
    }

    @Test
    public void formatDoseShouldDropTrailingZeros() {
        Assert.assertEquals("1", DosingInstructionsSupport.formatDose(1.0));
        Assert.assertEquals("0.5", DosingInstructionsSupport.formatDose(0.50));
        Assert.assertEquals("250", DosingInstructionsSupport.formatDose(250.0));
        Assert.assertEquals("", DosingInstructionsSupport.formatDose(null));
    }
}
