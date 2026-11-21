/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20230628 (64-bit version)
 * Copyright (c) 2000 - 2023 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of SSDT-MSIFAN.aml, Sun Nov 22 01:50:29 2026
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x00000313 (787)
 *     Revision         0x02
 *     Checksum         0xB8
 *     OEM ID           "HACK"
 *     OEM Table ID     "MSIFAN"
 *     OEM Revision     0x00000000 (0)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20230628 (539166248)
 */
DefinitionBlock ("", "SSDT", 2, "HACK", "MSIFAN", 0x00000000)
{
    External (_SB_.PCI0.LPCB.EC__, DeviceObj)
    External (_SB_.PCI0.LPCB.PS2K, DeviceObj)

    Scope (_SB.PCI0.LPCB.EC)
    {
        OperationRegion (MFER, EmbeddedControl, Zero, 0x0100)
        Field (MFER, ByteAcc, NoLock, Preserve)
        {
            Offset (0x98), 
                ,   7, 
            MFCB,   1, 
            Offset (0xA0), 
            MFV0,   8, 
            MFV1,   8, 
            MFV2,   8, 
            MFV3,   8, 
            MFV4,   8, 
            MFV5,   8, 
            MFV6,   8, 
            MFV7,   8, 
            Offset (0xF4), 
            MFFM,   8
        }

        Method (MFOK, 0, Serialized)
        {
            If (((((((((MFV0 == 0x31) && (
                MFV1 == 0x36)) && (MFV2 == 0x52)) && (MFV3 == 0x34)) && (MFV4 == 0x45)) && (MFV5 == 
                0x4D)) && (MFV6 == 0x53)) && (MFV7 == 0x31)))
            {
                Return (One)
            }

            Return (Zero)
        }
    }

    Scope (_SB.PCI0.LPCB.PS2K)
    {
        Name (RMCF, Package (0x02)
        {
            "Keyboard", 
            Package (0x02)
            {
                "Custom PS2 Map", 
                Package (0x02)
                {
                    Package (0x00){}, 
                    "e00a=e0f0"
                }
            }
        })
        Method (RKA0, 1, Serialized)
        {
            If (!Arg0)
            {
                Return (Zero)
            }

            If (!\_SB.PCI0.LPCB.EC.MFOK ())
            {
                Return (Zero)
            }

            Local0 = Zero
            Local1 = \_SB.PCI0.LPCB.EC.MFFM
            If ((Local1 == 0x1D))
            {
                Local0 = One
            }

            If ((Local1 == 0x4D))
            {
                Local0 = 0x02
            }

            If (\_SB.PCI0.LPCB.EC.MFCB)
            {
                Local0 = 0x03
            }

            Local0 = ((Local0 + One) % 0x04)
            If ((Local0 == Zero))
            {
                \_SB.PCI0.LPCB.EC.MFCB = Zero
                \_SB.PCI0.LPCB.EC.MFFM = 0x0D
                Notify (\_SB.PCI0.LPCB.PS2K, 0x0367)
            }

            If ((Local0 == One))
            {
                \_SB.PCI0.LPCB.EC.MFCB = Zero
                \_SB.PCI0.LPCB.EC.MFFM = 0x1D
                Notify (\_SB.PCI0.LPCB.PS2K, 0x0368)
            }

            If ((Local0 == 0x02))
            {
                \_SB.PCI0.LPCB.EC.MFCB = Zero
                \_SB.PCI0.LPCB.EC.MFFM = 0x4D
                Notify (\_SB.PCI0.LPCB.PS2K, 0x0369)
            }

            If ((Local0 == 0x03))
            {
                \_SB.PCI0.LPCB.EC.MFFM = 0x0D
                \_SB.PCI0.LPCB.EC.MFCB = One
                Notify (\_SB.PCI0.LPCB.PS2K, 0x036A)
            }

            Return (Zero)
        }
    }
}

