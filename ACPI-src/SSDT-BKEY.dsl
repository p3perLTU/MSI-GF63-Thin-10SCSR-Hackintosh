/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20230628 (64-bit version)
 * Copyright (c) 2000 - 2023 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of SSDT-BKEY.aml, Sun Nov 22 01:50:29 2026
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x00000129 (297)
 *     Revision         0x02
 *     Checksum         0x88
 *     OEM ID           "HACK"
 *     OEM Table ID     "BKEY"
 *     OEM Revision     0x00000000 (0)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20230628 (539166248)
 */
DefinitionBlock ("", "SSDT", 2, "HACK", "BKEY", 0x00000000)
{
    External (_SB_.PCI0.LPCB.EC__, DeviceObj)
    External (_SB_.PCI0.LPCB.EC__.XQB7, MethodObj)    // 0 Arguments
    External (_SB_.PCI0.LPCB.EC__.XQB8, MethodObj)    // 0 Arguments
    External (_SB_.PCI0.LPCB.PS2K, DeviceObj)

    Scope (_SB.PCI0.LPCB.EC)
    {
        Method (_QB7, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            If (_OSI ("Darwin"))
            {
                Notify (\_SB.PCI0.LPCB.PS2K, 0x0405)
            }
            Else
            {
                \_SB.PCI0.LPCB.EC.XQB7 ()
            }
        }

        Method (_QB8, 0, NotSerialized)  // _Qxx: EC Query, xx=0x00-0xFF
        {
            If (_OSI ("Darwin"))
            {
                Notify (\_SB.PCI0.LPCB.PS2K, 0x0406)
            }
            Else
            {
                \_SB.PCI0.LPCB.EC.XQB8 ()
            }
        }
    }
}

