import Foundation

/// The explanations, score example and exercise share a stable study ID.
struct FoundationLesson: Identifiable {
    let id: String
    let title: String
    let goal: String
    let idea: String
    let example: String
    let experiment: String
    let question: String
    let choices: [String]
    let answer: Int
    let reasoning: String
    let bars: Int

    init(_ id: String, _ title: String, _ goal: String, _ idea: String, _ example: String,
         _ experiment: String, _ question: String, _ choices: [String], _ answer: Int,
         _ reasoning: String, bars: Int = 1) {
        self.id = id
        self.title = title
        self.goal = goal
        self.idea = idea
        self.example = example
        self.experiment = experiment
        self.question = question
        self.choices = choices
        self.answer = answer
        self.reasoning = reasoning
        self.bars = bars
    }

    func excerpt(from lesson: Lesson) -> Lesson {
        lesson.selected(.both, bars: 0...(bars-1)) ?? lesson
    }

    static let reading = FoundationLesson(
        "reading", "Reading ahead", "Recognize the direction of a new pattern before your fingers move.",
        "Sight-reading means playing music you haven’t practiced. First find the starting note. Then scan for repeats, steps and skips. The shape gives you a plan even before you’ve named every note.",
        "Look at the first two noteheads. If they’re level, repeat the key. If the second is higher, move right. If it’s lower, move left.",
        "Say the first four moves aloud. Cover the keyboard labels and play the bar slowly. Keep your eyes one note ahead.",
        "Two notes in a row sit on the same line. What changes?",
        ["The key", "Only the start time", "The hand"], 1,
        "The height gives you the pitch. In this exercise, the next note on that same line means play the same key again on the next beat."
    )

    static func topic(for id: String) -> FoundationLesson? {
        if id == reading.id { return reading }
        return chapters.lazy.flatMap(\.topics).first { $0.id == id }
    }

    struct Chapter: Identifiable {
        let id: String
        let name: String
        let purpose: String
        let topics: [FoundationLesson]
    }

    static let chapters: [Chapter] = [
        Chapter(id:"I", name:"Finding notes", purpose:"Connect what you see on the page with what you feel under your fingers.", topics:[
            FoundationLesson(
                "first", "Middle C and the staff", "Find middle C on your Casio and recognize it on the page.",
                "Black keys come in groups of two and three. The white key just left of each pair is C. On your 61-key Casio, count the far-left key as the first C. The third C is middle C, also called C4. Keys to the right sound higher. Keys to the left sound lower.",
                "The five lines are the staff. Read from left to right. The curly symbol is a treble clef. Here, middle C sits on a short extra line called a ledger line. D sits in the gap above it. E sits on the bottom line.",
                "Find two different Cs. Play them in turn, then come back to middle C. Look at the page and say “C, D, E, D” as you play the first bar.",
                "Which note is on the bottom line of the treble staff?",
                ["Middle C", "D", "E"], 2,
                "Start on middle C’s short line. Move one step up into the gap for D, then one more step onto the bottom line for E."
            ),
            FoundationLesson(
                "five", "Steps and finger numbers", "Read a step up or down without naming every key.",
                "The white keys repeat C, D, E, F, G, A, B, then C again. In this exercise a step means moving to the next white key. On the staff that takes you from a line to a neighboring space, or from a space to a neighboring line.",
                "Finger numbers are suggestions for which finger to use. On either hand, the thumb is 1 and the little finger is 5. With your right thumb on C, each of the next four fingers rests on a neighboring white key.",
                "Play C, D, E, F using fingers 1, 2, 3, 4. Add G with finger 5, then come back down. Watch the direction of the notes as you move.",
                "Your right middle finger is on E. The next note is one step higher. Which key comes next?",
                ["D", "F", "G"], 1,
                "One step higher takes you one white key to the right, from E to F. In this position your ring finger plays F."
            ),
            FoundationLesson(
                "thirds", "Steps and skips", "Spot a third before you reach for the keys.",
                "An interval is the distance between two pitches. Count letter names including the start and end. C to E is a third because you count C, D, E. Your finger skips over the D.",
                "Notice how C, E and G occupy consecutive lines, including the little line for C. Moving to the next line skips a space. Moving to the next space skips a line. Both moves are thirds.",
                "Compare C–D with C–E. Keep your hand in the same place. Then try D–F and notice how a third looks when both notes sit in spaces.",
                "What is a third above D?",
                ["F", "E", "G"], 0,
                "Count D as one, E as two and F as three. The notes D and F sit in neighboring spaces."
            )
        ]),
        Chapter(id:"II", name:"Feeling the beat", purpose:"Keep a steady pulse while some notes last longer than others.", topics:[
            FoundationLesson(
                "length", "Beats, bars and note lengths", "Keep counting while a long note sounds.",
                "A beat is a steady pulse you can tap. A bar, also called a measure, groups beats between vertical lines. In 4/4, the top 4 means four beats per bar. The bottom 4 tells you a quarter note gets one beat. At 60 beats per minute each beat lasts one second.",
                "A filled notehead with a plain stem is a quarter note. A hollow head with a stem is a half note, worth two beats here. The first bar has three key presses but four beats. Hold C through 1 and 2, play D on 3, then E on 4.",
                "Tap four even beats with your left hand. With your right, press C just once on beat 1 and leave it down through beat 2. Try this before turning on the metronome.",
                "If you play a half note on beat 1, when does the next note start?",
                ["Beat 2", "Beat 3", "Beat 4"], 1,
                "A half note takes up beats 1 and 2. Keep counting as you hold it, then change keys on beat 3."
            ),
            FoundationLesson(
                "eighth", "Dividing a beat", "Fit two short notes into one beat without speeding up.",
                "Rhythm is the pattern of long and short sounds. The beat underneath stays steady. In 4/4 an eighth note takes half a beat. A single eighth note has a flag. Pairs can also share a horizontal beam in printed music.",
                "Count “one, two-and, three, four.” D lands on 2. E lands halfway to 3, on “and.” F still arrives on beat 3. You’ve played five notes in four beats.",
                "Tap your foot once per number. Clap twice during beat 2, once with your foot and once between taps. Then play the same pattern on the keys.",
                "How many beats do two eighth notes take together in 4/4?",
                ["One beat", "Two beats", "Half a beat"], 0,
                "Each eighth note takes half a beat. Two halves fill the same time as one quarter note."
            )
        ]),
        Chapter(id:"III", name:"Changing position", purpose:"Move beyond five keys and learn how the lower staff works.", topics:[
            FoundationLesson(
                "scale", "Octaves and thumb crossings", "Move from one C to the next with a single hand.",
                "An octave spans eight letter names when you count both ends. C, D, E, F, G, A, B, C form the ascending C major scale. The last C sounds higher, but both Cs sit just left of a pair of black keys.",
                "You have five fingers for eight notes. Play C, D, E with 1, 2, 3. Let your hand travel right and pass your thumb under to F. Play G, A, B, C with 2, 3, 4, 5.",
                "Isolate E–F–G. Go slowly with 3–1–2. On the way down, play G–F–E with 2–1–3, crossing your middle finger over your thumb.",
                "Which finger plays F on the way up in this scale?",
                ["Finger 4", "Finger 3", "Finger 1"], 2,
                "Putting the thumb on F leaves four fingers ready for G, A, B and the higher C.", bars:2
            ),
            FoundationLesson(
                "bass", "Reading bass clef", "Use a landmark to find the C below middle C.",
                "A clef tells you which pitches the lines and spaces represent. Bass clef is useful for lower notes. Its two dots sit on either side of the F line, the second line from the top. That F is below middle C.",
                "Starting at the bottom, the spaces in bass clef spell A, C, E, G. The second space is C3. Find it on your piano by moving from middle C to the next C to the left.",
                "Place your left little finger on C3. Move to D with your ring finger, then to E with your middle finger. Watch the notes rise even as the finger numbers get smaller.",
                "Which bass clef space holds C3, counting from the bottom?",
                ["First", "Second", "Third"], 1,
                "The first space is A. Go up to the line for B, then into the second space for C."
            ),
            FoundationLesson(
                "bass2", "Left-hand intervals", "Use a familiar skip with the fingers of your left hand.",
                "Finger numbers start at the thumb on both hands. With the left hand resting on C3 through G3, finger 5 is on C, 4 on D, 3 on E, 2 on F and 1 on G.",
                "C, E and G are in neighboring spaces on this staff. Each skip takes you a third higher. That moves you toward your left thumb as you play 5, 3, 1.",
                "Keep your fingertips close to the keys. Play C–E–G–E with 5–3–1–3, then say the letter names without watching your hand.",
                "Which finger rests on G in this left-hand position?",
                ["Thumb", "Middle", "Little"], 0,
                "The left thumb sits on the right side of this group of keys. That puts finger 1 on G, the highest note in the group."
            )
        ]),
        Chapter(id:"IV", name:"Playing together", purpose:"Read vertically to coordinate two pitches, then two hands.", topics:[
            FoundationLesson(
                "double", "Stacked notes", "Play two notes with one coordinated movement.",
                "Read across the page to see when notes start. Read vertically to see which notes start together. Two pitches played at once form a pair called a dyad. You’ll see the same stacking in larger chords.",
                "The first two hollow heads are C and E. Their centers line up, so press both keys together with fingers 1 and 3. Both notes last two beats. On beat 3, play D and F together with 2 and 4.",
                "Rest on C and E before pressing. Listen for one clean start. If you hear two separate starts, slow down and prepare both fingers together.",
                "How do you play two notes stacked at the same point?",
                ["Low key first", "High key first", "Both at once"], 2,
                "The vertical position tells you the pitch. Their shared horizontal position tells you to start them together."
            ),
            FoundationLesson(
                "fifths", "A fifth and a common tone", "Keep track of a note that stays the same while another moves.",
                "Count C, D, E, F, G and you get a fifth from C to G. When the bottom note changes from C to D, the distance shrinks to a fourth. G belongs to both pairs. That makes it their common tone.",
                "Watch the upper notehead stay on the same line. Play C and G with 1 and 5, then D and G with 2 and 5. Press G again with each new pair.",
                "Play only the lower notes first. Add the repeated G once you can follow the changing bottom note. Listen for the gap narrowing.",
                "Which pitch do C–G and D–G share?",
                ["C", "D", "G"], 2,
                "G stays on top. Look for the notehead that keeps its height while the lower one moves."
            ),
            FoundationLesson(
                "anchor", "Two staves, one pulse", "Hold a bass note while your right hand keeps moving.",
                "Piano music often joins a treble staff and a bass staff into a grand staff. The two rows share a timeline. In this exercise your right hand reads the upper row and your left hand reads the lower one.",
                "The lower C has a hollow head and no stem. That’s a whole note, worth four beats in 4/4. Play both Cs on beat 1. Hold C3 while the right hand moves through D, E and D.",
                "Count aloud while you hold the low C. Tap four beats with the right hand first. Then replace the taps with notes. Listen for an unbroken bass sound.",
                "What does your left hand do on beat 2 of this bar?",
                ["Hold C", "Play C again", "Release C"], 0,
                "The whole note lasts all four beats. The next right-hand note starts while the lower C continues."
            ),
            FoundationLesson(
                "together", "Preparing the next bar", "Change the bass on beat 1 without interrupting the melody.",
                "The first beat of a bar is called the downbeat. Here it’s the moment when both hands start a new note. You can prepare that landing by reading the next bass note while you finish the current bar.",
                "In bar 1 your left hand plays C3. In bar 2 it moves up one step to D3. Your right hand starts those bars on C4 and F4. Look down the two staves to find each pair.",
                "Practice those two downbeats alone. Then fill in the right-hand notes. If the change feels rushed, slow down and look for the next bass note on beat 4.",
                "Which pair starts the second bar?",
                ["C3 and C4", "D3 and F4", "G3 and G4"], 1,
                "The bass rises from C3 to D3. Directly above that D3, the right hand starts the new bar on F4.", bars:2
            )
        ])
    ]
}
