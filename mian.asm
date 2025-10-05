; BookingSystem.asm
; MASM + Irvine32.inc
; Hotel and Restaurant Booking System
; Follows the structure/style of the sample provided by the user.
;
; Features:
; - Main menu (Hotel, Restaurant, Exit)
; - Hotel booking (Single=500, Double=900, Suite=1500), nights 1-30
; - Restaurant booking (Breakfast=150, Lunch=250, Dinner=400), qty 1-20
; - Multiple bookings accepted (asks after each booking)
; - Validation of inputs with re-prompting
; - Procedures: ShowMainMenu, HotelBooking, RestaurantBooking, AskMore, ShowSummary
; - Keeps cumulative totals and displays grand total
; - Uses Irvine32 ReadInt/WriteDec/WriteString
;
INCLUDE irvine32.inc

.data
; Main menu prompt
mainMenu BYTE 0Dh,0Ah,
         "MAIN MENU",0Dh,0Ah,
         "1. Hotel Booking",0Dh,0Ah,
         "2. Restaurant Booking",0Dh,0Ah,
         "3. Exit",0Dh,0Ah,
         "Choose option (1-3): ",0

; Hotel menu
hotelMenu BYTE 0Dh,0Ah,
          "HOTEL ROOM TYPES",0Dh,0Ah,
          "1. Single  - 500 per night",0Dh,0Ah,
          "2. Double  - 900 per night",0Dh,0Ah,
          "3. Suite   - 1500 per night",0Dh,0Ah,
          "Choose room type (1-3): ",0

hotelNightsMsg BYTE 0Dh,0Ah,"Enter number of nights (1-30): ",0

; Restaurant menu
restMenu BYTE 0Dh,0Ah,
         "RESTAURANT MEAL TYPES",0Dh,0Ah,
         "1. Breakfast - 150 per meal",0Dh,0Ah,
         "2. Lunch     - 250 per meal",0Dh,0Ah,
         "3. Dinner    - 400 per meal",0Dh,0Ah,
         "Choose meal type (1-3): ",0

mealQtyMsg BYTE 0Dh,0Ah,"Enter number of meals (1-20): ",0

; Generic invalid option message
invalidMsg BYTE 0Dh,0Ah,"Invalid option. Try again.",0

; After booking, ask if user wants to add another booking
moreMsg BYTE 0Dh,0Ah,"Do you want to make another booking? (1=Yes, 0=No): ",0

; Cost labels
hotelCostMsg BYTE 0Dh,0Ah,"Hotel booking cost: R",0
mealCostMsg  BYTE 0Dh,0Ah,"Meal booking cost: R",0
grandMsg     BYTE 0Dh,0Ah,"GRAND TOTAL: R",0

summaryHeader BYTE 0Dh,0Ah,"BOOKING SUMMARY",0Dh,0Ah,0
hotelSummaryRoomsMsg BYTE "Total hotel nights booked: ",0
hotelSummaryCostMsg  BYTE "Total hotel cost: R",0
mealSummaryCountMsg  BYTE "Total meals booked: ",0
mealSummaryCostMsg   BYTE "Total meal cost: R",0

; Arrays for rates
hotelRates DWORD 500, 900, 1500
mealRates  DWORD 150, 250, 400

; Cumulative totals and counters
totalHotelCost DWORD 0
totalHotelNights DWORD 0
hotelBookingsCount DWORD 0

totalMealCost DWORD 0
totalMealsCount DWORD 0
mealBookingsCount DWORD 0

.code
main PROC
    ; main program loop
    call ShowMainMenu
    ; exit program
    exit
main ENDP

; -------------------------
; ShowMainMenu - loop for main choices
; -------------------------
ShowMainMenu PROC
    mov esi, OFFSET mainMenu

mainLoop:
    ; display main menu and get choice
    mov edx, OFFSET mainMenu
    call WriteString
    call ReadInt
    call CRLF

    cmp eax, 1
    je DoHotel
    cmp eax, 2
    je DoMeal
    cmp eax, 3
    je ShowSummaryAndExit
    ; invalid -> show message and loop
    mov edx, OFFSET invalidMsg
    call WriteString
    jmp mainLoop

DoHotel:
    call HotelBooking
    jmp mainLoop

DoMeal:
    call RestaurantBooking
    jmp mainLoop

ShowSummaryAndExit:
    call ShowSummary
    ret
ShowMainMenu ENDP

; -------------------------
; HotelBooking - handles one hotel booking (and allows repeats)
; Input/Output: uses ReadInt for inputs
; Updates global totals: totalHotelCost, totalHotelNights, hotelBookingsCount
; -------------------------
HotelBooking PROC
    push ebp
    mov ebp, esp

HotelBooking_Repeat:
    ; Show hotel menu
    mov edx, OFFSET hotelMenu
    call WriteString

    call ReadInt          ; returns choice in EAX (1..3)
    call CRLF
    cmp eax, 1
    jb Hotel_InvalidChoice
    cmp eax, 3
    ja Hotel_InvalidChoice

    ; Convert choice to 0-based index
    dec eax
    mov ebx, eax          ; ebx = index 0..2

    ; Ask number of nights
    mov edx, OFFSET hotelNightsMsg
    call WriteString
    call ReadInt
    call CRLF
    mov ecx, eax          ; ecx = nights input

    ; validate nights 1..30
    cmp ecx, 1
    jb Hotel_InvalidNights
    cmp ecx, 30
    ja Hotel_InvalidNights

    ; compute cost: rate * nights
    mov esi, OFFSET hotelRates
    mov eax, [esi + ebx*4]  ; eax = rate
    imul eax, ecx           ; eax = rate * nights

    ; show cost for this booking
    mov edx, OFFSET hotelCostMsg
    call WriteString
    call WriteDec
    call CRLF

    ; add to cumulative totals
    ; totalHotelCost += eax
    mov ebx, eax
    mov esi, OFFSET totalHotelCost
    mov edx, [esi]
    add edx, ebx
    mov [esi], edx

    ; totalHotelNights += ecx
    mov esi, OFFSET totalHotelNights
    mov ebx, [esi]
    add ebx, ecx
    mov [esi], ebx

    ; increment hotelBookingsCount
    mov esi, OFFSET hotelBookingsCount
    inc DWORD PTR [esi]

    ; ask if want another hotel booking
    mov edx, OFFSET moreMsg
    call WriteString
    call ReadInt
    call CRLF
    cmp eax, 1
    je HotelBooking_Repeat
    ; any other value -> return to main menu
    jmp HotelBooking_End

Hotel_InvalidChoice:
    mov edx, OFFSET invalidMsg
    call WriteString
    jmp HotelBooking_Repeat

Hotel_InvalidNights:
    mov edx, OFFSET invalidMsg
    call WriteString
    jmp HotelBooking_Repeat

HotelBooking_End:
    pop ebp
    ret
HotelBooking ENDP


; RestaurantBooking - handles one meal booking (and allows repeats)
; Updates: totalMealCost, totalMealsCount, mealBookingsCount

RestaurantBooking PROC
    push ebp
    mov ebp, esp

MealBooking_Repeat:
    mov edx, OFFSET restMenu
    call WriteString

    call ReadInt          ; choice 1..3
    call CRLF
    cmp eax, 1
    jb Meal_InvalidChoice
    cmp eax, 3
    ja Meal_InvalidChoice

    dec eax
    mov ebx, eax          ; ebx = meal index 0..2

    ; quantity of meals
    mov edx, OFFSET mealQtyMsg
    call WriteString
    call ReadInt
    call CRLF
    mov ecx, eax          ; ecx = qty

    ; validate 1..20
    cmp ecx, 1
    jb Meal_InvalidQty
    cmp ecx, 20
    ja Meal_InvalidQty

    ; cost = rate * qty
    mov esi, OFFSET mealRates
    mov eax, [esi + ebx*4]
    imul eax, ecx         ; eax = cost

    ; display booking cost
    mov edx, OFFSET mealCostMsg
    call WriteString
    call WriteDec
    call CRLF

    ; add to cumulative totals
    ; totalMealCost += eax
    mov ebx, eax
    mov esi, OFFSET totalMealCost
    mov edx, [esi]
    add edx, ebx
    mov [esi], edx

    ; totalMealsCount += ecx
    mov esi, OFFSET totalMealsCount
    mov ebx, [esi]
    add ebx, ecx
    mov [esi], ebx

    ; increment mealBookingsCount
    mov esi, OFFSET mealBookingsCount
    inc DWORD PTR [esi]

    ; ask if want another meal booking
    mov edx, OFFSET moreMsg
    call WriteString
    call ReadInt
    call CRLF
    cmp eax, 1
    je MealBooking_Repeat
    jmp MealBooking_End

Meal_InvalidChoice:
    mov edx, OFFSET invalidMsg
    call WriteString
    jmp MealBooking_Repeat

Meal_InvalidQty:
    mov edx, OFFSET invalidMsg
    call WriteString
    jmp MealBooking_Repeat

MealBooking_End:
    pop ebp
    ret
RestaurantBooking ENDP


; ShowSummary - displays cumulative booking totals and grand total

ShowSummary PROC
    ; header
    mov edx, OFFSET summaryHeader
    call WriteString

    ; hotel nights
    mov edx, OFFSET hotelSummaryRoomsMsg
    call WriteString
    mov eax, totalHotelNights
    call WriteDec
    call CRLF

    ; hotel cost
    mov edx, OFFSET hotelSummaryCostMsg
    call WriteString
    mov eax, totalHotelCost
    call WriteDec
    call CRLF

    ; meal count
    mov edx, OFFSET mealSummaryCountMsg
    call WriteString
    mov eax, totalMealsCount
    call WriteDec
    call CRLF

    ; meal cost
    mov edx, OFFSET mealSummaryCostMsg
    call WriteString
    mov eax, totalMealCost
    call WriteDec
    call CRLF

    ; grand total = totalHotelCost + totalMealCost
    mov eax, totalHotelCost
    add eax, totalMealCost
    mov edx, OFFSET grandMsg
    call WriteString
    call WriteDec
    call CRLF

    ; End message / return to caller (or exit)
    call CRLF
    ret
ShowSummary ENDP

END main
