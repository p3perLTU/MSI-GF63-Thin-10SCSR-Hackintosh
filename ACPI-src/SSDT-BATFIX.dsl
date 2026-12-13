/*
 * SSDT-BATFIX v3 - MSI GF63 Thin 10SCSR (MS-16R4)
 *
 * Problem: around AC plug/unplug the EC briefly returns 0 for the battery
 * capacity registers (OSC at 0xBC/0xBD, sometimes MFC too). _BST then reports
 * 0 mAh remaining and _BIF 0 mAh full charge; macOS shows 1 %.
 *
 * Fix (macOS only, Windows untouched):
 *  _BST: refill OSC with the firmware's UPBI; if MFC reads 0, return the last
 *        good status; if remaining capacity reads 0, report the last good one.
 *  _BIF: if design / full-charge capacity read 0, report the last good ones.
 *
 * Needs ACPI patches (Table DSDT, Count 1):
 *   _BST -> XBST  Find 141B5F42535400  Replace 141B5842535400
 *   _BIF -> XBIF  Find 14275F42494600  Replace 14275842494600
 */
DefinitionBlock ("", "SSDT", 2, "EIGA", "BATFIX", 0x00000003)
{
    External (_SB_.PCI0.LPCB.EC__, DeviceObj)
    External (_SB_.PCI0.LPCB.EC__.MYEC, IntObj)
    External (_SB_.PCI0.LPCB.EC__.OSC1, FieldUnitObj)
    External (_SB_.PCI0.LPCB.EC__.OSC2, FieldUnitObj)
    External (_SB_.PCI0.LPCB.EC__.MFCL, FieldUnitObj)
    External (_SB_.PCI0.LPCB.EC__.MFCH, FieldUnitObj)
    External (_SB_.PCI0.LPCB.EC__.BAT1, DeviceObj)
    External (_SB_.PCI0.LPCB.EC__.BAT1.UPBI, MethodObj)
    External (_SB_.PCI0.LPCB.EC__.BAT1.XBST, MethodObj)
    External (_SB_.PCI0.LPCB.EC__.BAT1.XBIF, MethodObj)

    Scope (\_SB.PCI0.LPCB.EC.BAT1)
    {
        Name (LRCP, Zero)
        Name (LSOK, Zero)
        Name (LSTA, Package (0x04) { Zero, Zero, Zero, Zero })
        Name (LDCP, Zero)
        Name (LFCC, Zero)

        Method (_BST, 0, Serialized)
        {
            If (_OSI ("Darwin"))
            {
                If (\_SB.PCI0.LPCB.EC.MYEC)
                {
                    If ((\_SB.PCI0.LPCB.EC.MFCL == Zero) && (\_SB.PCI0.LPCB.EC.MFCH == Zero))
                    {
                        If (LSOK)
                        {
                            Return (LSTA)
                        }
                    }
                    ElseIf ((\_SB.PCI0.LPCB.EC.OSC1 == Zero) && (\_SB.PCI0.LPCB.EC.OSC2 == Zero))
                    {
                        \_SB.PCI0.LPCB.EC.BAT1.UPBI ()
                    }
                }
            }

            Local0 = \_SB.PCI0.LPCB.EC.BAT1.XBST ()
            If (_OSI ("Darwin"))
            {
                Local1 = DerefOf (Local0 [0x02])
                If ((Local1 == Zero) || (Local1 == 0xFFFFFFFF))
                {
                    If (LRCP)
                    {
                        Local0 [0x02] = LRCP
                    }
                }
                Else
                {
                    LRCP = Local1
                    LSTA = Local0
                    LSOK = One
                }
            }

            Return (Local0)
        }

        Method (_BIF, 0, Serialized)
        {
            Local0 = \_SB.PCI0.LPCB.EC.BAT1.XBIF ()
            If (_OSI ("Darwin"))
            {
                Local1 = DerefOf (Local0 [One])
                If ((Local1 == Zero) || (Local1 == 0xFFFFFFFF))
                {
                    If (LDCP)
                    {
                        Local0 [One] = LDCP
                    }
                }
                Else
                {
                    LDCP = Local1
                }

                Local1 = DerefOf (Local0 [0x02])
                If ((Local1 == Zero) || (Local1 == 0xFFFFFFFF))
                {
                    If (LFCC)
                    {
                        Local0 [0x02] = LFCC
                    }
                }
                Else
                {
                    LFCC = Local1
                }
            }

            Return (Local0)
        }
    }
}
