INCLUDE c:\Users\Hamza\.vscode\extensions\istareatscreens.masm-runner-0.9.1\native\irvine\Irvine32.inc

MAX_SLOTS       = 8
NAME_LEN        = 50
ID_LEN          = 50
VEH_NUM_LEN     = 20
RATE_RICKSHAW   = 20
RATE_CAR        = 30
RATE_BUS        = 50

.data
filename        BYTE "parking.dat",0
fileHandle      HANDLE ?
currentUserName BYTE NAME_LEN DUP(0)
currentUserId   BYTE ID_LEN DUP(0)

occupied        BYTE MAX_SLOTS DUP(0)
vehTypeArr      BYTE MAX_SLOTS DUP(0)
entryHourArr    BYTE MAX_SLOTS DUP(0)
entryMinArr     BYTE MAX_SLOTS DUP(0)
userNameArr     BYTE MAX_SLOTS * NAME_LEN DUP(0)
userIdArr       BYTE MAX_SLOTS * ID_LEN DUP(0)
vehNumArr       BYTE MAX_SLOTS * VEH_NUM_LEN DUP(0)

totalEarnings   DWORD 0
currentCount    DWORD 0
rickshawCount   DWORD 0
carCount        DWORD 0
busCount        DWORD 0

menuMsg         BYTE 0Dh,0Ah,"======================================",0Dh,0Ah
                BYTE "      PARKING MANAGEMENT SYSTEM",0Dh,0Ah
                BYTE "======================================",0Dh,0Ah
                BYTE "1. Park Rickshaw   (Rs 20/hr)",0Dh,0Ah
                BYTE "2. Park Car        (Rs 30/hr)",0Dh,0Ah
                BYTE "3. Park Bus        (Rs 50/hr)",0Dh,0Ah
                BYTE "4. Show All Records",0Dh,0Ah
                BYTE "5. Check-Out Vehicle",0Dh,0Ah
                BYTE "6. Show Total Earnings",0Dh,0Ah
                BYTE "7. Search Vehicle by Number",0Dh,0Ah
                BYTE "8. Exit",0Dh,0Ah
                BYTE "Choice: ",0

promptUserName  BYTE "User name : ",0
promptUserID    BYTE "User ID   : ",0
promptVehNum    BYTE "Vehicle # : ",0
promptEntryHour BYTE "Entry hour (0-23): ",0
promptEntryMin  BYTE "Entry min  (0-59): ",0
promptExitHour  BYTE "Exit  hour (0-23): ",0
promptExitMin   BYTE "Exit  min  (0-59): ",0
promptSlot      BYTE "Check-out slot (1-8): ",0
promptSearch    BYTE "Enter vehicle number to search: ",0

msgParkFull     BYTE "Parking is full!",0Dh,0Ah,0
msgParkOK       BYTE "Vehicle parked successfully.",0Dh,0Ah,0
msgBadChoice    BYTE "Invalid choice.",0Dh,0Ah,0
msgBadTime      BYTE "Invalid time.",0Dh,0Ah,0
msgEmptyLot     BYTE "No vehicles parked.",0Dh,0Ah,0
msgSlotEmpty    BYTE "That slot is already empty.",0Dh,0Ah,0
msgNotFound     BYTE "Vehicle not found.",0Dh,0Ah,0
msgReceiptHdr   BYTE 0Dh,0Ah,"====== CHECK-OUT RECEIPT ======",0Dh,0Ah,0
msgCharge       BYTE "Parking charge: Rs ",0
msgEarnings     BYTE "Total earnings: Rs ",0
msgCheckedOut   BYTE "Check-out complete.",0Dh,0Ah,0
msgGoodbye      BYTE "Goodbye!",0Dh,0Ah,0
msgFileError    BYTE "No data file, starting fresh.",0Dh,0Ah,0
msgDivider      BYTE "---------------------------------",0Dh,0Ah,0
pauseMsg        BYTE 0Dh,0Ah,"Press any key to continue...",0

tempStr         BYTE 100 DUP(0)
slotIndex       DWORD ?
chargeAmount    DWORD ?
billedHours     DWORD ?
entryTotal      DWORD ?
exitTotal       DWORD ?
vehTypeTemp     BYTE ?
searchBuf       BYTE VEH_NUM_LEN DUP(0)
exitHourSaved   BYTE ?
exitMinSaved    BYTE ?
msgFoundAt      BYTE "Vehicle found at slot: ",0

.code


; ClearScreen - simple portable screen clear using blank lines

ClearScreen PROC
    push ecx
    mov ecx, 35
cs_loop:
    call Crlf
    loop cs_loop
    pop ecx
    ret
ClearScreen ENDP


; PauseScreen - waits before returning to menu

PauseScreen PROC
    mov edx, OFFSET pauseMsg
    call WriteString
    call ReadChar
    call Crlf
    ret
PauseScreen ENDP


; ZeroByteArray – fill ECX bytes at EDI with 0

ZeroByteArray PROC
    push eax
    xor eax, eax
    rep stosb
    pop eax
    ret
ZeroByteArray ENDP


; StrCopy – copy null-terminated string ESI -> EDI, max EDX bytes
StrCopy PROC
    pushad
    mov ecx, edx
    jecxz sc_done
sc_loop:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    test al, al
    jz sc_done
    loop sc_loop
    dec edi
    mov BYTE PTR [edi], 0
sc_done:
    popad
    ret
StrCopy ENDP


; StrCmp – compare null-terminated strings at ESI and EDI, ZF=1 if equal

StrCmp PROC
    push esi
    push edi
strcmp_loop:
    mov al, [esi]
    mov ah, [edi]
    cmp al, ah
    jne strcmp_done
    cmp al, 0
    je strcmp_done
    inc esi
    inc edi
    jmp strcmp_loop
strcmp_done:
    pop edi
    pop esi
    ret
StrCmp ENDP


; InitAllData

InitAllData PROC
    pushad
    mov ecx, MAX_SLOTS
    mov edi, OFFSET occupied
    call ZeroByteArray
    mov ecx, MAX_SLOTS
    mov edi, OFFSET vehTypeArr
    call ZeroByteArray
    mov ecx, MAX_SLOTS
    mov edi, OFFSET entryHourArr
    call ZeroByteArray
    mov ecx, MAX_SLOTS
    mov edi, OFFSET entryMinArr
    call ZeroByteArray
    mov ecx, MAX_SLOTS * NAME_LEN
    mov edi, OFFSET userNameArr
    call ZeroByteArray
    mov ecx, MAX_SLOTS * ID_LEN
    mov edi, OFFSET userIdArr
    call ZeroByteArray
    mov ecx, MAX_SLOTS * VEH_NUM_LEN
    mov edi, OFFSET vehNumArr
    call ZeroByteArray
    mov totalEarnings, 0
    mov currentCount, 0
    mov rickshawCount, 0
    mov carCount, 0
    mov busCount, 0
    popad
    ret
InitAllData ENDP


; RebuildStats – recount vehicles from arrays

RebuildStats PROC
    pushad
    mov currentCount, 0
    mov rickshawCount, 0
    mov carCount, 0
    mov busCount, 0
    xor esi, esi
rs_loop:
    cmp esi, MAX_SLOTS
    jge rs_done
    cmp occupied[esi], 0
    je rs_next
    inc currentCount
    movzx eax, vehTypeArr[esi]
    cmp eax, 1
    je rs_rick
    cmp eax, 2
    je rs_car
    inc busCount
    jmp rs_next
rs_rick:
    inc rickshawCount
    jmp rs_next
rs_car:
    inc carCount
rs_next:
    inc esi
    jmp rs_loop
rs_done:
    popad
    ret
RebuildStats ENDP


; FindFreeSlot – returns EAX = index or -1

FindFreeSlot PROC
    xor eax, eax
ffs_loop:
    cmp eax, MAX_SLOTS
    jge ffs_full
    cmp occupied[eax], 0
    je ffs_found
    inc eax
    jmp ffs_loop
ffs_full:
    mov eax, -1
ffs_found:
    ret
FindFreeSlot ENDP

; GetSlotAddress – ECX = index, EDI = base, EDX = elem size, returns EDI = addr

GetSlotAddress PROC
    mov eax, ecx
    imul eax, edx
    add edi, eax
    ret
GetSlotAddress ENDP


; SaveData – write everything to file
SaveData PROC
    pushad
    mov edx, OFFSET filename
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je sv_end
    mov fileHandle, eax

    mov eax, fileHandle
    mov edx, OFFSET totalEarnings
    mov ecx, 4
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET occupied
    mov ecx, MAX_SLOTS
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET vehTypeArr
    mov ecx, MAX_SLOTS
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET entryHourArr
    mov ecx, MAX_SLOTS
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET entryMinArr
    mov ecx, MAX_SLOTS
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET userNameArr
    mov ecx, MAX_SLOTS * NAME_LEN
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET userIdArr
    mov ecx, MAX_SLOTS * ID_LEN
    call WriteToFile

    mov eax, fileHandle
    mov edx, OFFSET vehNumArr
    mov ecx, MAX_SLOTS * VEH_NUM_LEN
    call WriteToFile

    mov eax, fileHandle
    call CloseFile
sv_end:
    popad
    ret
SaveData ENDP


; LoadData – read from file, or initialise if missing

LoadData PROC
    pushad
    mov edx, OFFSET filename
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je ld_new
    mov fileHandle, eax

    mov eax, fileHandle
    mov edx, OFFSET totalEarnings
    mov ecx, 4
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET occupied
    mov ecx, MAX_SLOTS
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET vehTypeArr
    mov ecx, MAX_SLOTS
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET entryHourArr
    mov ecx, MAX_SLOTS
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET entryMinArr
    mov ecx, MAX_SLOTS
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET userNameArr
    mov ecx, MAX_SLOTS * NAME_LEN
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET userIdArr
    mov ecx, MAX_SLOTS * ID_LEN
    call ReadFromFile
    jc ld_error

    mov eax, fileHandle
    mov edx, OFFSET vehNumArr
    mov ecx, MAX_SLOTS * VEH_NUM_LEN
    call ReadFromFile

    mov eax, fileHandle
    call CloseFile

    call RebuildStats
    jmp ld_done

ld_error:
    mov eax, fileHandle
    call CloseFile
ld_new:
    mov edx, OFFSET msgFileError
    call WriteString
    call InitAllData
ld_done:
    popad
    ret
LoadData ENDP


; PrintVehType – prints type name from AL (1,2,3)

PrintVehType PROC
    cmp al, 1
    jne pvt_car
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'R'
    mov BYTE PTR [edx+1], 'i'
    mov BYTE PTR [edx+2], 'c'
    mov BYTE PTR [edx+3], 'k'
    mov BYTE PTR [edx+4], 's'
    mov BYTE PTR [edx+5], 'h'
    mov BYTE PTR [edx+6], 'a'
    mov BYTE PTR [edx+7], 'w'
    mov BYTE PTR [edx+8], 0
    jmp pvt_print
pvt_car:
    cmp al, 2
    jne pvt_bus
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'C'
    mov BYTE PTR [edx+1], 'a'
    mov BYTE PTR [edx+2], 'r'
    mov BYTE PTR [edx+3], 0
    jmp pvt_print
pvt_bus:
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'B'
    mov BYTE PTR [edx+1], 'u'
    mov BYTE PTR [edx+2], 's'
    mov BYTE PTR [edx+3], 0
pvt_print:
    call WriteString
    ret
PrintVehType ENDP

; ParkVehicle – AL = vehicle type (1,2,3)

ParkVehicle PROC
    pushad
    call ClearScreen
    mov vehTypeTemp, al

    call FindFreeSlot
    cmp eax, -1
    jne park_have_slot
    mov edx, OFFSET msgParkFull
    call WriteString
    jmp park_end

park_have_slot:
    mov slotIndex, eax

    ; vehicle number
    mov edx, OFFSET promptVehNum
    call WriteString
    mov edx, OFFSET tempStr
    mov ecx, VEH_NUM_LEN
    call ReadString

    ; store veh number
    mov ecx, slotIndex
    mov edi, OFFSET vehNumArr
    mov edx, VEH_NUM_LEN
    call GetSlotAddress
    mov esi, OFFSET tempStr
    call StrCopy

    ; store user name
    mov ecx, slotIndex
    mov edi, OFFSET userNameArr
    mov edx, NAME_LEN
    call GetSlotAddress
    mov esi, OFFSET currentUserName
    call StrCopy

    ; store user ID
    mov ecx, slotIndex
    mov edi, OFFSET userIdArr
    mov edx, ID_LEN
    call GetSlotAddress
    mov esi, OFFSET currentUserId
    call StrCopy

    ; vehicle type
    mov ecx, slotIndex
    mov edi, OFFSET vehTypeArr
    add edi, ecx
    mov al, vehTypeTemp
    mov [edi], al

    ; entry hour
    mov edx, OFFSET promptEntryHour
    call WriteString
    call ReadInt
    cmp eax, 23
    ja park_time_err
    mov ecx, slotIndex
    mov edi, OFFSET entryHourArr
    add edi, ecx
    mov [edi], al

    ; entry minute
    mov edx, OFFSET promptEntryMin
    call WriteString
    call ReadInt
    cmp eax, 59
    ja park_time_err
    mov ecx, slotIndex
    mov edi, OFFSET entryMinArr
    add edi, ecx
    mov [edi], al

    ; mark occupied
    mov ecx, slotIndex
    mov edi, OFFSET occupied
    add edi, ecx
    mov BYTE PTR [edi], 1

    ; update counters
    inc currentCount
    mov al, vehTypeTemp
    cmp al, 1
    jne park_not_rick
    inc rickshawCount
    jmp park_save
park_not_rick:
    cmp al, 2
    jne park_bus
    inc carCount
    jmp park_save
park_bus:
    inc busCount
park_save:
    call SaveData
    mov edx, OFFSET msgParkOK
    call WriteString
    jmp park_end

park_time_err:
    mov edx, OFFSET msgBadTime
    call WriteString
park_end:
    popad
    ret
ParkVehicle ENDP

; ShowParkedList – display all occupied slots

ShowParkedList PROC
    pushad
    cmp currentCount, 0
    jne spl_has_vehicles
    mov edx, OFFSET msgEmptyLot
    call WriteString
    jmp spl_end

spl_has_vehicles:
    mov edx, OFFSET msgDivider
    call WriteString
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'S'
    mov BYTE PTR [edx+1], 'l'
    mov BYTE PTR [edx+2], 'o'
    mov BYTE PTR [edx+3], 't'
    mov BYTE PTR [edx+4], ' '
    mov BYTE PTR [edx+5], 'T'
    mov BYTE PTR [edx+6], 'y'
    mov BYTE PTR [edx+7], 'p'
    mov BYTE PTR [edx+8], 'e'
    mov BYTE PTR [edx+9], ' '
    mov BYTE PTR [edx+10], 'V'
    mov BYTE PTR [edx+11], 'e'
    mov BYTE PTR [edx+12], 'h'
    mov BYTE PTR [edx+13], ' '
    mov BYTE PTR [edx+14], 'U'
    mov BYTE PTR [edx+15], 's'
    mov BYTE PTR [edx+16], 'e'
    mov BYTE PTR [edx+17], 'r'
    mov BYTE PTR [edx+18], ' '
    mov BYTE PTR [edx+19], 'E'
    mov BYTE PTR [edx+20], 'n'
    mov BYTE PTR [edx+21], 't'
    mov BYTE PTR [edx+22], 'r'
    mov BYTE PTR [edx+23], 'y'
    mov BYTE PTR [edx+24], 0
    call WriteString
    call Crlf

    xor esi, esi
spl_loop:
    cmp esi, MAX_SLOTS
    jge spl_done
    cmp occupied[esi], 0
    je spl_next

    ; slot number
    mov eax, esi
    inc eax
    call WriteInt
    mov al, '.'
    call WriteChar
    mov al, ' '
    call WriteChar

    ; vehicle type
    movzx eax, vehTypeArr[esi]
    call PrintVehType
    mov al, ' '
    call WriteChar

    ; vehicle number
    push esi
    mov ecx, esi
    mov edi, OFFSET vehNumArr
    mov edx, VEH_NUM_LEN
    call GetSlotAddress
    mov edx, edi
    call WriteString
    pop esi
    mov al, ' '
    call WriteChar

    ; user name
    push esi
    mov ecx, esi
    mov edi, OFFSET userNameArr
    mov edx, NAME_LEN
    call GetSlotAddress
    mov edx, edi
    call WriteString
    pop esi
    mov al, ' '
    call WriteChar

    ; entry time
    movzx eax, entryHourArr[esi]
    call WriteInt
    mov al, ':'
    call WriteChar
    movzx eax, entryMinArr[esi]
    call WriteInt
    call Crlf

spl_next:
    inc esi
    jmp spl_loop
spl_done:
    mov edx, OFFSET msgDivider
    call WriteString
spl_end:
    popad
    ret
ShowParkedList ENDP


; ShowFullRecord – display list and statistics

ShowFullRecord PROC
    pushad
    call ClearScreen
    call ShowParkedList
    mov edx, OFFSET msgEarnings
    call WriteString
    mov eax, totalEarnings
    call WriteInt
    call Crlf
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'T'
    mov BYTE PTR [edx+1], 'o'
    mov BYTE PTR [edx+2], 't'
    mov BYTE PTR [edx+3], 'a'
    mov BYTE PTR [edx+4], 'l'
    mov BYTE PTR [edx+5], ' '
    mov BYTE PTR [edx+6], 'v'
    mov BYTE PTR [edx+7], 'e'
    mov BYTE PTR [edx+8], 'h'
    mov BYTE PTR [edx+9], ':'
    mov BYTE PTR [edx+10], ' '
    mov BYTE PTR [edx+11], 0
    call WriteString
    mov eax, currentCount
    call WriteInt
    call Crlf
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'R'
    mov BYTE PTR [edx+1], 'i'
    mov BYTE PTR [edx+2], 'c'
    mov BYTE PTR [edx+3], 'k'
    mov BYTE PTR [edx+4], ':'
    mov BYTE PTR [edx+5], ' '
    mov BYTE PTR [edx+6], 0
    call WriteString
    mov eax, rickshawCount
    call WriteInt
    call Crlf
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'C'
    mov BYTE PTR [edx+1], 'a'
    mov BYTE PTR [edx+2], 'r'
    mov BYTE PTR [edx+3], ':'
    mov BYTE PTR [edx+4], ' '
    mov BYTE PTR [edx+5], 0
    call WriteString
    mov eax, carCount
    call WriteInt
    call Crlf
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'B'
    mov BYTE PTR [edx+1], 'u'
    mov BYTE PTR [edx+2], 's'
    mov BYTE PTR [edx+3], ':'
    mov BYTE PTR [edx+4], ' '
    mov BYTE PTR [edx+5], 0
    call WriteString
    mov eax, busCount
    call WriteInt
    call Crlf
    popad
    ret
ShowFullRecord ENDP


; CheckOutVehicle – remove vehicle, calculate charge

CheckOutVehicle PROC
    pushad
    call ClearScreen
    cmp currentCount, 0
    jne co_has_vehicles
    mov edx, OFFSET msgEmptyLot
    call WriteString
    jmp co_end

co_has_vehicles:
    call ShowParkedList
    mov edx, OFFSET promptSlot
    call WriteString
    call ReadInt
    dec eax
    cmp eax, MAX_SLOTS
    jb co_valid_slot
    mov edx, OFFSET msgBadChoice
    call WriteString
    jmp co_end
co_valid_slot:
    mov slotIndex, eax
    cmp occupied[eax], 1
    je co_occupied
    mov edx, OFFSET msgSlotEmpty
    call WriteString
    jmp co_end

co_occupied:
    ; get entry time in minutes
    movzx ebx, entryHourArr[eax]
    movzx ecx, entryMinArr[eax]
    mov eax, 60
    mul ebx
    add eax, ecx
    mov entryTotal, eax

    ; ask exit time
    mov edx, OFFSET promptExitHour
    call WriteString
    call ReadInt
    cmp eax, 23
    ja co_time_err
    mov exitHourSaved, al
    mov edx, OFFSET promptExitMin
    call WriteString
    call ReadInt
    cmp eax, 59
    ja co_time_err
    mov exitMinSaved, al

    ; exit total minutes
    movzx ebx, exitHourSaved
    movzx ecx, exitMinSaved
    mov eax, 60
    mul ebx
    add eax, ecx
    mov exitTotal, eax

    ; minutes parked
    mov eax, exitTotal
    sub eax, entryTotal
    jns co_positive
    add eax, 1440          ; overnight (24*60)
co_positive:
    ; ceiling hours
    mov ebx, 60
    xor edx, edx
    div ebx                ; eax = hours, edx = minutes remainder
    cmp edx, 0
    je co_ceil_done
    inc eax
co_ceil_done:
    cmp eax, 0
    jg co_bill_hours
    mov eax, 1             ; minimum 1 hour
co_bill_hours:
    mov billedHours, eax

    ; get rate
    mov ecx, slotIndex
    mov al, vehTypeArr[ecx]
    cmp al, 1
    je co_rate_rick
    cmp al, 2
    je co_rate_car
    mov ebx, RATE_BUS
    jmp co_calc
co_rate_rick:
    mov ebx, RATE_RICKSHAW
    jmp co_calc
co_rate_car:
    mov ebx, RATE_CAR
co_calc:
    mov eax, billedHours
    mul ebx
    mov chargeAmount, eax
    add totalEarnings, eax

    ; print receipt
    mov edx, OFFSET msgReceiptHdr
    call WriteString
    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'S'
    mov BYTE PTR [edx+1], 'l'
    mov BYTE PTR [edx+2], 'o'
    mov BYTE PTR [edx+3], 't'
    mov BYTE PTR [edx+4], ':'
    mov BYTE PTR [edx+5], ' '
    mov BYTE PTR [edx+6], 0
    call WriteString
    mov eax, slotIndex
    inc eax
    call WriteInt
    call Crlf

    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'T'
    mov BYTE PTR [edx+1], 'y'
    mov BYTE PTR [edx+2], 'p'
    mov BYTE PTR [edx+3], 'e'
    mov BYTE PTR [edx+4], ':'
    mov BYTE PTR [edx+5], ' '
    mov BYTE PTR [edx+6], 0
    call WriteString
    mov ecx, slotIndex
    mov al, vehTypeArr[ecx]
    call PrintVehType
    call Crlf

    mov edx, OFFSET tempStr
    mov BYTE PTR [edx], 'V'
    mov BYTE PTR [edx+1], 'e'
    mov BYTE PTR [edx+2], 'h'
    mov BYTE PTR [edx+3], ':'
    mov BYTE PTR [edx+4], ' '
    mov BYTE PTR [edx+5], 0
    call WriteString
    mov ecx, slotIndex
    mov edi, OFFSET vehNumArr
    mov edx, VEH_NUM_LEN
    call GetSlotAddress
    mov edx, edi
    call WriteString
    call Crlf

    mov edx, OFFSET msgCharge
    call WriteString
    mov eax, chargeAmount
    call WriteInt
    call Crlf

    ; clear slot
    mov ecx, slotIndex
    mov edi, OFFSET occupied
    add edi, ecx
    mov BYTE PTR [edi], 0

    ; update counters
    dec currentCount
    mov ecx, slotIndex
    mov al, vehTypeArr[ecx]
    cmp al, 1
    jne co_dec_car
    dec rickshawCount
    jmp co_save
co_dec_car:
    cmp al, 2
    jne co_dec_bus
    dec carCount
    jmp co_save
co_dec_bus:
    dec busCount
co_save:
    call SaveData
    mov edx, OFFSET msgCheckedOut
    call WriteString
    jmp co_end

co_time_err:
    mov edx, OFFSET msgBadTime
    call WriteString
co_end:
    popad
    ret
CheckOutVehicle ENDP


; SearchVehicle – find slot by vehicle number

SearchVehicle PROC
    pushad
    call ClearScreen
    mov edx, OFFSET promptSearch
    call WriteString
    mov edx, OFFSET searchBuf
    mov ecx, VEH_NUM_LEN
    call ReadString

    xor esi, esi
sv_loop:
    cmp esi, MAX_SLOTS
    jge sv_not_found
    cmp occupied[esi], 0
    je sv_next

    ; compare vehicle numbers
    push esi
    mov ecx, esi
    mov edi, OFFSET vehNumArr
    mov edx, VEH_NUM_LEN
    call GetSlotAddress
    mov esi, edi
    mov edi, OFFSET searchBuf
    call StrCmp
    pop esi
    jz sv_found

sv_next:
    inc esi
    jmp sv_loop

sv_found:
    mov edx, OFFSET msgFoundAt
    call WriteString
    mov eax, esi
    inc eax
    call WriteInt
    call Crlf
    jmp sv_end

sv_not_found:
    mov edx, OFFSET msgNotFound
    call WriteString
sv_end:
    popad
    ret
SearchVehicle ENDP


; MAIN PROCEDURE

main PROC
    call LoadData
    call ClearScreen

    mov edx, OFFSET promptUserName
    call WriteString
    mov edx, OFFSET currentUserName
    mov ecx, NAME_LEN
    call ReadString

    mov edx, OFFSET promptUserID
    call WriteString
    mov edx, OFFSET currentUserId
    mov ecx, ID_LEN
    call ReadString
    call Crlf

main_menu:
    call ClearScreen
    mov edx, OFFSET menuMsg
    call WriteString
    call ReadChar
    call Crlf

    cmp al, '1'
    je opt_rick
    cmp al, '2'
    je opt_car
    cmp al, '3'
    je opt_bus
    cmp al, '4'
    je opt_show
    cmp al, '5'
    je opt_checkout
    cmp al, '6'
    je opt_earnings
    cmp al, '7'
    je opt_search
    cmp al, '8'
    je opt_exit

    mov edx, OFFSET msgBadChoice
    call WriteString
    call PauseScreen
    jmp main_menu

opt_rick:
    mov al, 1
    call ParkVehicle
    call PauseScreen
    jmp main_menu
opt_car:
    mov al, 2
    call ParkVehicle
    call PauseScreen
    jmp main_menu
opt_bus:
    mov al, 3
    call ParkVehicle
    call PauseScreen
    jmp main_menu
opt_show:
    call ShowFullRecord
    call PauseScreen
    jmp main_menu
opt_checkout:
    call CheckOutVehicle
    call PauseScreen
    jmp main_menu
opt_earnings:
    call ClearScreen
    mov edx, OFFSET msgEarnings
    call WriteString
    mov eax, totalEarnings
    call WriteInt
    call Crlf
    call PauseScreen
    jmp main_menu
opt_search:
    call SearchVehicle
    call PauseScreen
    jmp main_menu
opt_exit:
    call SaveData
    call ClearScreen
    mov edx, OFFSET msgGoodbye
    call WriteString
    exit

main ENDP
END main