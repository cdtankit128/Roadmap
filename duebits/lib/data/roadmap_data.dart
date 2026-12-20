import '../models/roadmap_models.dart';

final List<Phase> roadmapData = [
  Phase(
    id: 'phase-1',
    number: 'Phase I',
    headline: 'Fix Your Online Presence',
    byline: '// Week 1 · GitHub · LinkedIn · Resume · Portfolio',
    weeks: [
      Week(
        id: 'w1',
        icon: '🔧',
        title: 'Week 1 — GitHub Cleanup & Deployment',
        desc:
            'Right now your GitHub shows basic HTML/CSS projects. Recruiters who visit will think you\'re a beginner. Your actual Spring Boot project with Razorpay, Gemini API, and Docker needs to be front and center — this week fixes that completely.',
        badge: 'Do This First ⚡',
        defaultOpen: true,
        sections: [
          TaskSection(
            heading: 'GitHub — Make Your Project Public Safely',
            tasks: [
              RoadmapTask(
                id: 't1',
                title: 'Create `.env` file with all secret keys',
                desc:
                    'Move all sensitive values here — Gmail credentials, Razorpay key, Gemini API key, JWT secret, SendGrid key, and Google Maps key. Use this in Spring Boot via \${ENV_VAR_NAME} in application.properties. Never hardcode secrets directly in your code files.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
              RoadmapTask(
                id: 't2',
                title: 'Add `.gitignore` that excludes `.env` and build files',
                desc:
                    'Your `.gitignore` must list: `.env`, `target/`, `*.class`, `node_modules/`, `dist/`, `.env.local`. Run `git status` before every push to confirm `.env` is NOT tracked. If it was previously committed, run `git rm -r --cached .env` and regenerate all your API keys immediately.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
              RoadmapTask(
                id: 't3',
                title:
                    'Push main Spring Boot + React project to GitHub as public',
                desc:
                    'Once `.env` is safely ignored, set the repository to public. This is the single most important step this week — without a public repo, recruiters cannot verify your skills no matter how good your resume looks. A live codebase is proof of capability.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
              RoadmapTask(
                id: 't4',
                title: 'Write a professional README.md for the project',
                desc:
                    'Include: project name & one-line description, full tech stack with icons (Spring Boot, JWT, WebSocket, React, Docker, Razorpay, Gemini API, Google Maps, SendGrid), 2-3 screenshots or a GIF demo, setup & run instructions, and the live deployed link. A great README is the difference between a recruiter spending 10 seconds vs 3 minutes on your repo.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
              RoadmapTask(
                id: 't5',
                title:
                    'Pin your main project as the top repo and hide weak ones',
                desc:
                    'Go to GitHub profile → "Customize your pins" → unpin Registration Form, Banking UI etc. and pin your Spring Boot project. The first 6 pinned repos are what every recruiter sees in the first 5 seconds. Right now, those repos are actively hurting your chances.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
              RoadmapTask(
                id: 't6',
                title: 'Update GitHub bio, location, and website link',
                desc:
                    'Set bio to: "Java | Spring Boot | React | Docker | Building scalable full-stack apps | Open to Remote Internships". Add India as location, your portfolio URL as website, and your email. A complete profile signals seriousness. Recruiters do check these details.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
            ],
          ),
          TaskSection(
            heading: 'Deploy — Make It Live & Accessible',
            tasks: [
              RoadmapTask(
                id: 't7',
                title:
                    'Deploy Spring Boot backend on Railway or Render (free tier)',
                desc:
                    'Railway and Render both offer free tier hosting for Java/Spring Boot apps. Connect your GitHub repo, add all environment variables in their dashboard (never in code), and deploy. A live backend URL in your README is a massive credibility boost — it proves your project actually runs and isn\'t just code on a screen.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
              RoadmapTask(
                id: 't8',
                title:
                    'Verify React frontend on Vercel connects to deployed backend',
                desc:
                    'Your portfolio is already on Vercel — great start! Now update the API base URL in your React app (likely in a config file or `.env`) to point to your Railway/Render URL instead of `localhost:8080`. Test every feature end-to-end on the live URL. Broken live demos look worse than no demo at all.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
            ],
          ),
          TaskSection(
            heading: 'LinkedIn & Resume — Get Recruiter-Ready',
            tasks: [
              RoadmapTask(
                id: 't9',
                title:
                    'Update LinkedIn headline with keywords recruiters search',
                desc:
                    'Change your headline to: "Java Spring Boot Developer | React | Docker | Open to Remote Internships". LinkedIn\'s search algorithm heavily weights the headline. Recruiters who type "Java Spring Boot internship India" will now find you. This takes 30 seconds and could change everything.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't10',
                title:
                    'Add your project to LinkedIn under the "Projects" section',
                desc:
                    'Go to LinkedIn → Add section → Projects. Add your main project with the live demo link, a 3-line description, and skills tags (Java, Spring Boot, React, Docker, REST APIs). This section is often overlooked by freshers but recruiters actively look here to understand what you\'ve actually built.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't11',
                title: 'Turn on "Open to Work" in recruiter-only mode',
                desc:
                    'Go to LinkedIn → Open to → Finding a new job → set "Internship" as the job type → choose "Recruiters only". This hides the public green banner (so your current connections don\'t see it) but makes you appear in recruiter searches. Free, private, and very effective for getting inbound interest.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't12',
                title: 'Build a sharp 1-page ATS-friendly resume',
                desc:
                    'Use Overleaf (LaTeX template) or Resumake for clean formatting. Structure: Education → Skills → Projects → Certifications. In your project bullet points, lead with your rarest integrations: Razorpay payment gateway, Gemini AI API, real-time WebSocket, JWT auth, Docker containerization. These keywords are rare for a fresher and will make recruiters stop and read.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't13',
                title:
                    'Create fully filled Internshala and Wellfound profiles',
                desc:
                    'Internshala is India\'s biggest internship platform — complete your profile 100% (it boosts visibility), add your tech stack, available start date, and your project link. Wellfound (AngelList) connects you with global startups — your Docker and third-party API experience is exactly what early-stage startups need. Both are free and worth the 1-hour setup.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'phase-2',
    number: 'Phase II',
    headline: 'DSA Mastery — Java',
    byline:
        '// Week 1–8 · Kunal Kushwaha\'s Playlist + LeetCode Daily · 3-4 hrs/day',
    weeks: [
      Week(
        id: 'w2',
        icon: '📍',
        title: 'Week 1–2 — Functions, Arrays & Binary Search',
        desc:
            'You are here right now. Master functions fully before moving on — every DSA solution eventually calls functions. Arrays are the most-tested topic in internship coding rounds. Binary search alone appears in 30%+ of coding tests and must become muscle memory.',
        badge: 'Current Week 📍',
        defaultOpen: true,
        sections: [
          TaskSection(
            heading:
                'Kunal Lectures — Watch, Code Along, Don\'t Just Watch',
            tasks: [
              RoadmapTask(
                id: 't14',
                title:
                    'Functions & Methods — return types, overloading, pass-by-value',
                desc:
                    'Master: return types, parameters vs arguments, method overloading, and why Java is pass-by-value (not reference). After watching, write 5 functions from scratch without looking at notes — reverse a string, check even/odd, find factorial, compute fibonacci, check palindrome. Only move on when this feels natural.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't15',
                title:
                    'Arrays — declaration, traversal, 2D arrays, passing to functions',
                desc:
                    'Learn array declaration, accessing elements by index, forward/backward traversal with loops, and passing arrays to functions. Understand zero-based indexing deeply. Practice on paper first: find max value, find min value, reverse an array in-place, count how many times a number appears. These exact patterns repeat constantly in LeetCode easy problems.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't16',
                title:
                    'Binary Search — the exact template, every edge case',
                desc:
                    'Linear search checks every element O(n). Binary search cuts the array in half each step O(log n) — but only works on sorted arrays. The most common bugs: using `lo < hi` instead of `lo <= hi`, wrong mid formula (use `lo + (hi-lo)/2` to avoid overflow), wrong pointer updates. Practice until you can write it perfectly without thinking. This pattern appears in 20+ other problems.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't17',
                title:
                    'Sorting basics — Bubble, Selection, Insertion (theory + code)',
                desc:
                    'You won\'t implement these in production but interviewers WILL ask about them. Know time complexity: all three are O(n²) worst case, Insertion is O(n) best case (nearly sorted). Implement each from scratch once to understand the mechanics. Also know: in Java, `Arrays.sort()` uses Dual-Pivot QuickSort — always mention this if asked.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
            ],
          ),
          TaskSection(
            heading:
                'LeetCode — Your First Problems (Use the Think-Before-Code Framework)',
            tasks: [
              RoadmapTask(
                id: 't18',
                title: 'LC #1480 — Running Sum of 1D Array (Easy)',
                desc:
                    'Your very first LeetCode problem — perfect entry point. You just carry forward a running total: `result[i] = result[i-1] + nums[i]`. This "prefix sum" pattern is the building block for dozens of harder problems like range sum queries and subarray problems. Solve without hints, then read the editorial to see if there\'s a cleaner way to write it.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't19',
                title: 'LC #344 — Reverse String (Easy)',
                desc:
                    'Reverse a character array in-place using two pointers — one at start (left), one at end (right). Swap them and move inward until they meet. This "two pointer" pattern — where two index variables move toward each other — is foundational and appears in palindrome checks, sorted pair problems, and container problems.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't20',
                title: 'LC #412 — Fizz Buzz (Easy)',
                desc:
                    'Classic interview warmup that every company has used at some point. Tests modulo operator and if/else logic. Simple to solve — but practice writing it in the cleanest possible way with fewest conditions. Interviewers sometimes ask variations: "what if the divisors are dynamic?" Think about how you\'d handle that without 20 if-statements.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't21',
                title: 'LC #704 — Binary Search (Easy)',
                desc:
                    'Implement binary search from scratch — no library, no shortcuts. This forces you to internalize: the exact `while (lo <= hi)` condition, the `mid = lo + (hi-lo)/2` formula (avoids integer overflow), and when to move `lo = mid+1` vs `hi = mid-1`. Get this perfectly right. It is the base template for 20+ medium binary search variants.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't22',
                title: 'LC #283 — Move Zeroes (Easy)',
                desc:
                    'Move all zeroes to the end while keeping non-zero elements in their original order. Solve it in-place with O(1) extra space. Strategy: use a write pointer that only advances when you find a non-zero element, then fill the rest with zeroes. This "slow-fast pointer" pattern where one pointer writes and another reads is reused in many array problems.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't23',
                title: 'LC #27 — Remove Element (Easy)',
                desc:
                    'Remove all instances of a given value in-place and return the new length. Use a write pointer that only advances when an element is NOT the target. Understand why this works even though the array looks "messy" at the end — the judge only checks elements up to your returned length. Builds the fast-slow pointer mental model you\'ll need for linked lists later.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
            ],
          ),
        ],
      ),
      Week(
        id: 'w3',
        icon: '🗺️',
        title: 'Week 3–4 — Strings & HashMap',
        desc:
            'HashMap is the single most powerful tool in DSA interviews — it turns O(n²) brute-force into O(n) elegant solutions. Strings are the most common input type in coding rounds. Together, these two topics unlock solutions to nearly 40% of all Easy and Medium LeetCode problems.',
        badge: 'Most Asked in Internships 🔥',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Kunal Lectures',
            tasks: [
              RoadmapTask(
                id: 't24',
                title:
                    'Strings — StringBuilder, immutability, essential methods',
                desc:
                    'In Java, Strings are immutable — every `+` in a loop creates a new object, which is O(n²). Always use `StringBuilder` for string building in a loop. Essential methods to memorize: `charAt()`, `substring()`, `indexOf()`, `toCharArray()`, `toLowerCase()`, `trim()`, `split()`. Practice converting between String and char[] — this comes up constantly.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't25',
                title:
                    'HashMap & HashSet — complete mastery with patterns',
                desc:
                    'HashMap: key-value pairs, O(1) average for get/put/containsKey. HashSet: unique values, O(1) lookup. Learn `getOrDefault(key, 0)` for counting, `entrySet()` for iteration, and when to use Map vs Set. The magic pattern: "store something in a map, look it up later" converts O(n²) searches into O(n) single-pass solutions. This pattern appears in literally hundreds of problems.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't26',
                title:
                    'ArrayList & Collections — sorting, comparators, frequency',
                desc:
                    'Know: `Collections.sort()`, `Collections.reverse()`, `Collections.frequency()`. Custom sorting: `list.sort(Comparator.comparingInt(s -> s.length()))`. Understand difference: ArrayList = O(1) random access, LinkedList = O(1) insert at head. Interviewers ask this when discussing tradeoffs. Also: `Arrays.asList()` for quick list creation in tests.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
            ],
          ),
          TaskSection(
            heading: 'LeetCode Practice',
            tasks: [
              RoadmapTask(
                id: 't27',
                title:
                    'LC #1 — Two Sum (Easy) ← The Most Important Problem Ever',
                desc:
                    'THE most asked interview question of all time, at every company from Google to startups. Brute force = O(n²) nested loops. Optimal = O(n) using HashMap: for each number, check if `target - current` already exists in the map. If yes — found the pair. If no — store current number with its index. Memorize this "complement lookup" pattern — it unlocks 20+ other problems.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't28',
                title: 'LC #242 — Valid Anagram (Easy)',
                desc:
                    'Two strings are anagrams if they have identical character frequencies. Approach 1: HashMap — count chars in s1, decrement for s2, check all values are 0. Approach 2: use an int[26] array instead (faster for lowercase letters only). Know both. Classic character frequency pattern that forms the base of many string problems.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't29',
                title:
                    'LC #49 — Group Anagrams (Medium) ← First Real Medium',
                desc:
                    'Group strings that are anagrams of each other. Key insight: anagrams always produce the same string when sorted — use that as the HashMap key. Map key = sorted version of string, value = list of original strings that sort to that key. Your first real medium problem — take your time, draw it out on paper before coding.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't30',
                title: 'LC #169 — Majority Element (Easy)',
                desc:
                    'Find the element appearing more than n/2 times. HashMap approach: count each element, return the one with count greater than n/2. But there\'s a beautiful O(1) space solution — Boyer-Moore Voting Algorithm: maintain a candidate and a count, increment for match, decrement for mismatch, reset on zero. Interviewers almost always ask for the optimal version. Learn why it works.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't31',
                title:
                    'LC #387 — First Unique Character in a String (Easy)',
                desc:
                    'Find the first character in a string that appears exactly once. Two-pass: first pass counts frequency of every character using a HashMap or int[26] array. Second pass goes left-to-right and returns the index of the first character with frequency 1. Tests your ability to write clean two-pass code. Simple but tests logical structuring well.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't32',
                title: 'LC #383 — Ransom Note (Easy)',
                desc:
                    'Given a ransom note and a magazine, determine if the ransom note can be built using only letters from the magazine. Count character frequencies in the magazine, then check if the ransom note\'s character needs can all be satisfied. Classic frequency map problem — same pattern appears in "can you construct string X from string Y" questions across many interviews.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
            ],
          ),
        ],
      ),
      Week(
        id: 'w4',
        icon: '🔁',
        title: 'Week 5–6 — Recursion, Two Pointers & Sliding Window',
        desc:
            'These three are the most reusable patterns in all of DSA. Recursion is the gateway to Trees, Graphs, and Dynamic Programming. Two Pointers and Sliding Window are the two techniques that most often turn a brute-force O(n²) into an elegant O(n). Master these and you\'ll handle most internship coding rounds.',
        badge: 'Pattern Unlocks 🔓',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Concepts to Deeply Understand',
            tasks: [
              RoadmapTask(
                id: 't33',
                title:
                    'Recursion — base case, call stack, trust the function',
                desc:
                    'The key mental shift: trust the function to solve the smaller subproblem and just handle the current step. Always identify two things: (1) base case — when to stop, and (2) recursive case — break into smaller version. Draw the call stack on paper for factorial and fibonacci until you see it clearly. Then code: power of a number, count digits, sum of array — all recursively.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't34',
                title:
                    'Two Pointers — left/right converging pattern',
                desc:
                    'Use two index variables that typically start at opposite ends of an array and move toward each other. Works best on sorted arrays or when looking for pairs/triplets. Classic problems: palindrome check, pair with given sum in sorted array, container with most water. The key insight: based on a condition, move only one pointer — this avoids re-examining elements and achieves O(n).',
                tag: 'DSA',
                tagClass: 't-dsa',
              ),
              RoadmapTask(
                id: 't35',
                title:
                    'Sliding Window — fixed and variable window patterns',
                desc:
                    'A "window" is a contiguous subarray or substring that slides across the input. Fixed window (size k given): compute first window, then slide by adding right element and removing left. Variable window (size based on condition): expand right pointer, shrink left pointer when condition is violated, track the best valid window seen. One of the most reusable techniques across hundreds of problems.',
                tag: 'DSA',
                tagClass: 't-dsa',
              ),
            ],
          ),
          TaskSection(
            heading: 'LeetCode Practice',
            tasks: [
              RoadmapTask(
                id: 't36',
                title: 'LC #125 — Valid Palindrome (Easy)',
                desc:
                    'Check if a string is a palindrome ignoring non-alphanumeric characters and case differences. Use two pointers from both ends — skip non-alphanumeric chars, compare lowercase versions of valid chars. Tests: string cleaning + two pointer pattern together. Very common real interview warmup question at startups and mid-size companies.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't37',
                title:
                    'LC #167 — Two Sum II — Input Array Is Sorted (Medium)',
                desc:
                    'Like Two Sum but the array is already sorted — use two pointers instead of a HashMap. If `arr[left] + arr[right] > target`, move the right pointer left (to get a smaller sum). If less, move the left pointer right. If equal, return. Perfect for internalizing when to move which pointer and why — a concept that generalizes to 3-Sum and beyond.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't38',
                title: 'LC #643 — Maximum Average Subarray I (Easy)',
                desc:
                    'Find the subarray of length k with the highest average value. This is a fixed-size sliding window problem — compute the sum of the first k elements as your initial window, then slide: add the next element on the right, remove the element going off the left, update max. Your clean introduction to the sliding window template.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't39',
                title:
                    'LC #3 — Longest Substring Without Repeating Characters (Medium)',
                desc:
                    'The definitive variable sliding window problem. Use a HashSet to track characters in the current window. Expand by moving right pointer — if char is new, add to set and update max length. If char already in set, shrink window by moving left pointer and removing that char until no duplicate exists. This single problem teaches the complete variable window template used in dozens of others.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't40',
                title: 'LC #509 — Fibonacci Number (Easy)',
                desc:
                    'Compute the nth Fibonacci number. Solve it THREE ways: (1) plain recursion — clean but O(2^n), (2) recursion with memoization (store computed values to avoid re-computing) — O(n), (3) bottom-up iteration — O(n) time, O(1) space. Understanding all three approaches builds the mental bridge from recursion to dynamic programming.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
            ],
          ),
        ],
      ),
      Week(
        id: 'w5',
        icon: '🔗',
        title: 'Week 7–8 — Linked Lists, Stacks & Queues',
        desc:
            'These three data structures form the backbone of system design discussions later in your career. Linked lists test pointer manipulation under pressure. Stacks power expression evaluation, browser history, and the call stack itself. Queues are how BFS works in graphs — which you\'ll need in Phase 4.',
        badge: 'Core Data Structures',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Kunal Lectures',
            tasks: [
              RoadmapTask(
                id: 't41',
                title:
                    'LinkedList — node structure, insert, delete, traverse',
                desc:
                    'A linked list is a chain of Node objects where each node holds data + a `next` reference. Key operations: insert at head O(1), insert at tail O(n), delete a node by value, traverse to find an element. Build a custom singly linked list from scratch — don\'t rely on Java\'s built-in LinkedList. The pointer manipulation you learn here is what makes tree and graph problems understandable later.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't42',
                title:
                    'Stack — LIFO operations using ArrayDeque in Java',
                desc:
                    'Stack = Last In, First Out. In Java, always use `ArrayDeque` instead of the old `Stack` class (ArrayDeque is faster and not thread-synchronized). Operations: `push()`, `pop()`, `peek()`. Real-world use: function call stack, undo/redo, expression parsing, and the "next greater element" category of problems. Master the template: "while stack not empty, process top element."',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
              RoadmapTask(
                id: 't43',
                title:
                    'Queue — FIFO operations and why queues power BFS',
                desc:
                    'Queue = First In, First Out. In Java: `Queue q = new LinkedList<>()` with `offer()` to add (never `add()` — it throws on full), `poll()` to remove, `peek()` to view front. Queues are the data structure behind BFS — level-order tree traversal, shortest path in graphs, and web crawlers. You\'ll revisit this heavily in Phase 4 when you reach graphs.',
                tag: 'KUNAL',
                tagClass: 't-kunal',
              ),
            ],
          ),
          TaskSection(
            heading: 'LeetCode Practice',
            tasks: [
              RoadmapTask(
                id: 't44',
                title:
                    'LC #20 — Valid Parentheses (Easy) ← Classic Stack Problem',
                desc:
                    'Given a string of brackets, determine if all brackets are correctly matched and nested. Solution: push every opening bracket onto the stack. When you see a closing bracket, pop from stack and check if it\'s the matching opening bracket. If stack is empty at the end, valid. This exact "push open, pop and check close" pattern appears in 10+ other stack problems — internalize it here.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't45',
                title:
                    'LC #206 — Reverse Linked List (Easy) ← Must Know Cold',
                desc:
                    'Reverse a singly linked list in-place. Iterative: maintain three pointers — `prev = null`, `curr = head`, `next = null`. In each iteration: save `next = curr.next`, redirect `curr.next = prev`, advance `prev = curr` and `curr = next`. Also understand the recursive version. This pointer reversal logic is the base for dozens of linked list problems — you must be able to write it instantly without thinking.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't46',
                title: 'LC #141 — Linked List Cycle Detection (Easy)',
                desc:
                    'Detect if a linked list has a cycle. Use Floyd\'s Tortoise & Hare algorithm: one pointer moves 1 step (`slow = slow.next`), another moves 2 steps (`fast = fast.next.next`). If they ever meet, there\'s a cycle. If fast reaches null, no cycle. This "fast-slow pointer" concept is elegant and generalizes to finding the cycle start, the middle of a linked list, and more.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't47',
                title: 'LC #21 — Merge Two Sorted Lists (Easy)',
                desc:
                    'Merge two sorted linked lists into one sorted list. Use the "dummy head" technique: create a dummy node to start, always attach the smaller current node from either list, advance that list\'s pointer. After the loop, attach whichever list has remaining nodes. This dummy head pattern avoids special-casing the head and appears in many linked list merge/sort problems.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't48',
                title: 'LC #155 — Min Stack (Medium)',
                desc:
                    'Design a stack that supports push, pop, top, and retrieving the minimum element — all in O(1) time. The trick: maintain a second stack that records the current minimum at each state. When you push, push `min(newVal, currentMin)` onto the min stack. When you pop, pop from both stacks. This "design" style question — where you build a data structure — is very common in internship technical rounds.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'phase-3',
    number: 'Phase III',
    headline: 'Internship Applications',
    byline:
        '// Week 4–8 · Run Parallel to DSA · Apply Daily',
    weeks: [
      Week(
        id: 'w6',
        icon: '📨',
        title: 'Week 4–5 — Start Applying Aggressively',
        desc:
            'Don\'t wait until you feel "ready" — start applying at Week 4 while doing DSA in parallel. Your Spring Boot + Razorpay + Gemini API project is already stronger than 90% of fresher applicants. The internship market rewards volume and early movers. Applying to 10-15 per day is the minimum viable effort.',
        badge: 'Volume Game 📬',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Daily Application Targets',
            tasks: [
              RoadmapTask(
                id: 't49',
                title: 'Apply to 10–15 internships daily on Internshala',
                desc:
                    'Filter by: Java, Spring Boot, Backend, Fullstack, Remote. Apply to every relevant posting from the last 7 days. Use a saved cover letter template you personalize per company in 2-3 sentences (mention their product specifically). Track applications in a simple spreadsheet — date applied, company, status, follow-up date.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't50',
                title:
                    'Apply to 5+ internships daily on LinkedIn (Easy Apply)',
                desc:
                    'Set job alert for: "Java internship remote India", "Spring Boot intern", "Backend developer intern". Use LinkedIn Easy Apply for faster submissions. Check new postings every morning — newer applications get seen first. Also engage with company posts in your target field to raise your profile visibility organically.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't51',
                title:
                    'Apply on Wellfound (AngelList) — global startup internships',
                desc:
                    'Wellfound shows startups actively hiring. Your stack (Docker, third-party API integrations, WebSocket real-time features) is exactly what early-stage startups need. These companies move fast — you might hear back within days. Set your profile to "looking for work" and message founders directly if the company is small enough.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't52',
                title:
                    'Apply on Unstop for hackathons + internship listings',
                desc:
                    'Unstop (formerly D2C) hosts both hackathons and internships. Participating in hackathons even without winning adds projects, teamwork experience, and credibility to your resume. Filter for "internship" and "tech" category listings. Many companies post exclusively here targeting college students.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't53',
                title:
                    'Apply on HackerEarth and HackerRank job boards',
                desc:
                    'Both platforms have job boards where companies specifically seek candidates who have demonstrated coding ability on their platform. Complete HackerRank Java and Spring Boot certifications first — having the badge on your profile + applying through their job board is a strong combination that bypasses initial screening rounds.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
            ],
          ),
          TaskSection(
            heading:
                'Interview Preparation — Prepare These Before First Interview',
            tasks: [
              RoadmapTask(
                id: 't54',
                title:
                    'Prepare your "Tell me about your project" 2-minute answer',
                desc:
                    'This will be asked in every single internship interview. Structure it as: Problem → Solution → Tech Choices → Challenges → Result. Example: "I built a service booking platform where users book services in real-time. I chose Spring Boot for the backend because [reason], implemented WebSocket for real-time notifications, integrated Razorpay for payments, and Gemini AI for smart recommendations. The toughest challenge was [specific thing] and I solved it by [approach]." Practice until it flows naturally.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't55',
                title:
                    'Prepare answers for "Why did you choose JWT / WebSocket / Docker?"',
                desc:
                    'For each major tech in your project, prepare a 2-3 sentence rationale. JWT: "Stateless auth that scales horizontally without server-side session storage." WebSocket: "Needed bidirectional real-time communication that HTTP polling can\'t efficiently provide." Docker: "Containerization ensures my app runs identically in development and production — eliminates \'works on my machine\' problems." Interviewers love when freshers can articulate WHY, not just WHAT.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't56',
                title: '"Biggest challenge in your project" answer',
                desc:
                    'Pick a genuine technical challenge you faced (not "time management"). Describe the problem clearly, what approaches you tried that didn\'t work, what finally worked, and what you learned. This question tests problem-solving mindset, not just outcome. Interviewers don\'t expect perfect solutions — they want to see how you think under uncertainty.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't57',
                title:
                    'Do 1 mock interview per week (with a friend or Pramp)',
                desc:
                    'Use Pramp (free, pairs you with another developer) or ask a friend to ask you 2 technical + 3 HR questions on video. The goal is to get comfortable thinking out loud while being watched — this is a skill separate from just knowing the answers. Record yourself once to check pace, filler words, and confidence. Very uncomfortable but extremely effective.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
            ],
          ),
        ],
      ),
      Week(
        id: 'w7',
        icon: '⚡',
        title: 'Week 6–8 — Internship Coding Rounds',
        desc:
            'Most remote internship coding rounds give you 60-90 minutes for 2-3 problems. They test arrays, strings, HashMap, and basic recursion — exactly what you\'ll have covered by now. The goal this week is to build speed and accuracy under timed conditions, and to treat any assignment round like a real product.',
        badge: 'Crack The Round ⚡',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Coding Round Specific Prep',
            tasks: [
              RoadmapTask(
                id: 't58',
                title:
                    'Practice timed LeetCode — 30 minute timer per problem',
                desc:
                    'Set a strict 30-minute timer for each problem. This mimics real coding round pressure. If you don\'t solve it in 30 minutes, stop, read the solution, understand it fully, close the tab, and re-code it from scratch. Never copy-paste solutions. The cycle of struggle → understand → reproduce builds far better retention than reading solutions immediately.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't59',
                title:
                    'Complete LeetCode Top Interview 150 — Easy section fully',
                desc:
                    'This curated list covers every pattern that appears in real company interviews. Prioritize the Easy problems first — at this stage, solving all Easy problems cleanly matters more than struggling with Hard problems. As you go through them, tag which pattern each problem uses (two pointer, hashmap, sliding window etc.) — this pattern recognition is what speeds up your thinking in actual rounds.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
              RoadmapTask(
                id: 't60',
                title:
                    'Revise Spring Boot core concepts for technical interview questions',
                desc:
                    'Be ready to explain: REST API design principles (stateless, proper HTTP verbs, meaningful status codes), exception handling with `@ControllerAdvice`, JPA relationships (`@OneToMany`, `@ManyToMany`), and the difference between `@Component`, `@Service`, `@Repository`, and `@Controller`. These are asked in almost every Java backend internship interview alongside the coding round.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't61',
                title:
                    'Practice SQL — joins, subqueries, GROUP BY on HackerRank',
                desc:
                    'Many internship coding tests include 1-2 SQL questions alongside Java. Focus on: INNER JOIN, LEFT JOIN, GROUP BY with HAVING, subqueries in WHERE clause, and aggregate functions (COUNT, SUM, AVG, MAX). Complete HackerRank\'s SQL Easy section — 20 problems that cover 90% of what appears in internship tests. Your existing MySQL experience from the project is a strong foundation.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't62',
                title:
                    'For any assignment round — treat it like a real production project',
                desc:
                    'If a company gives you a take-home assignment (e.g., "build a REST API for a to-do app"), add: Docker containerization, proper README with setup instructions, input validation and error handling, and at least one unit test. This level of polish is extremely rare among internship applicants and instantly puts you in the top 5%. It\'s often the deciding factor between two equally skilled candidates.',
                tag: 'PROJECT',
                tagClass: 't-proj',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'phase-4',
    number: 'Phase IV',
    headline: 'Job Ready — Advanced DSA & System Design',
    byline:
        '// Month 3–6 · Striver\'s A2Z + Aditya Verma DP + Job Applications',
    weeks: [
      Week(
        id: 'w8',
        icon: '🌳',
        title: 'Month 3–4 — Trees, Graphs & Dynamic Programming',
        desc:
            'Trees appear in ~25% of technical interview questions at product companies. Graphs power social networks, maps, and recommendation systems — and interviewers love them. Dynamic Programming is the hardest topic in DSA but the most respected when you solve it. Use Striver\'s A2Z sheet for trees/graphs and Aditya Verma\'s playlist for DP.',
        badge: 'Product Company Level',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading:
                'Advanced Topics — Use Striver\'s A2Z Sheet + Aditya Verma DP Playlist',
            tasks: [
              RoadmapTask(
                id: 't63',
                title:
                    'Binary Trees — all traversals, height, diameter, LCA',
                desc:
                    'Master: inorder, preorder, postorder (recursive first, then iterative with stack), level-order (BFS with queue), height of tree, diameter (longest path between any two nodes), and Lowest Common Ancestor. These five topics cover 80% of tree interview questions. Draw the tree on paper and trace every traversal by hand before coding — visual understanding is everything here.',
                tag: 'DSA',
                tagClass: 't-dsa',
              ),
              RoadmapTask(
                id: 't64',
                title:
                    'Binary Search Tree — insert, delete, validate, search',
                desc:
                    'BST property: all left nodes smaller than root, all right nodes larger. Key operations: insert O(h), search O(h), delete (3 cases: leaf, one child, two children — hardest one to implement). Validate a BST (not just checking left < root < right for each node — you need min/max bounds). LCA in BST is simpler than in a regular binary tree — know both.',
                tag: 'DSA',
                tagClass: 't-dsa',
              ),
              RoadmapTask(
                id: 't65',
                title:
                    'Graphs — BFS, DFS, cycle detection, connected components',
                desc:
                    'Represent graphs as adjacency lists (HashMap or ArrayList of lists). BFS uses a Queue — explores level by level, good for shortest path. DFS uses recursion or explicit Stack — good for connectivity, cycle detection. Always use a `visited` set/boolean array to avoid infinite loops. Practice: number of islands, find if path exists, detect cycle in directed/undirected graph.',
                tag: 'DSA',
                tagClass: 't-dsa',
              ),
              RoadmapTask(
                id: 't66',
                title:
                    'Dynamic Programming — Aditya Verma\'s playlist (Memoization to Tabulation)',
                desc:
                    'DP = recursion + storing results to avoid recomputing. Start with Aditya Verma\'s playlist — he teaches DP through patterns (knapsack, subset sum, LCS etc.) which is far more effective than problem-by-problem. Learn the mental journey: identify recursion → add memoization (top-down) → convert to tabulation (bottom-up) → optimize space. This progression is how you tackle any new DP problem.',
                tag: 'DSA',
                tagClass: 't-dsa',
              ),
              RoadmapTask(
                id: 't67',
                title:
                    'Complete 50+ Medium LeetCode problems total by end of Month 4',
                desc:
                    'Track this number explicitly. At 50 medium problems, you\'ll have seen enough patterns that most new medium problems will feel familiar. Focus on variety — don\'t do 20 array problems and ignore graphs. Use Striver\'s A2Z sheet as your guide — it\'s organized by pattern and ensures comprehensive coverage without gaps.',
                tag: 'LEETCODE',
                tagClass: 't-lc',
              ),
            ],
          ),
        ],
      ),
      Week(
        id: 'w9',
        icon: '🏗️',
        title: 'Month 5–6 — System Design Basics + Final Job Push',
        desc:
            'System design for freshers is not about designing Twitter at Google scale — it\'s about understanding why architectural decisions are made. You\'ve already used Spring Boot, WebSocket, Docker, JWT, and MySQL in a real project. Now connect those experiences to formal design vocabulary and start applying for full-time jobs with everything you\'ve built.',
        badge: 'Final Push 🔥',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'System Design — Fresher Level Fundamentals',
            tasks: [
              RoadmapTask(
                id: 't68',
                title:
                    'Monolith vs Microservices — and how your project relates',
                desc:
                    'Monolith: single deployable unit, simple to develop, hard to scale individual components. Microservices: each service independent, scales individually, but complex to manage. Your Spring Boot project is a monolith — you can speak about it intelligently and mention: "In a production setting with high traffic on the payment module, I\'d consider extracting it as a separate service."',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't69',
                title:
                    'REST vs WebSocket — when to use which and why',
                desc:
                    'REST: stateless, request-response, great for CRUD operations, cacheable. WebSocket: persistent bidirectional connection, low latency, perfect for real-time (chat, live notifications, games). You\'ve implemented WebSocket in your project — explain it in interviews as: "I chose WebSocket over polling because polling would create N API calls per second per user, while WebSocket maintains a single persistent connection." This is a great design answer.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't70',
                title:
                    'Database fundamentals — indexing, normalization, caching basics',
                desc:
                    'Indexing: speeds up SELECT queries at the cost of slower INSERT/UPDATE. Add indexes on columns you filter/sort by frequently. Normalization: 1NF/2NF/3NF — reduces data redundancy. Know when to denormalize for performance. Caching: store frequent reads in Redis or in-memory to reduce database load. Understand: what to cache, when to invalidate, and the tradeoff with stale data.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't71',
                title:
                    'JWT auth flow and OAuth basics — explain end-to-end',
                desc:
                    'JWT flow: user logs in → server validates credentials → server generates JWT (header.payload.signature) → client stores token → client sends token in Authorization header on each request → server validates signature → grants access. You\'ve implemented this — practice explaining it step-by-step without notes. OAuth: used for "Login with Google/GitHub" — understand the concept (delegating auth to a trusted provider) even if you haven\'t implemented it.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't72',
                title:
                    'Docker fundamentals — explain containers vs VMs, your Dockerfile',
                desc:
                    'Container vs VM: containers share the host OS kernel (lightweight, fast startup), VMs run a full OS (heavy, slow). Docker image = blueprint, container = running instance. You\'ve Dockerized your project — be able to explain your `Dockerfile`: base image choice, copying code, setting environment variables, exposing ports, and running the app. Interviewers love that you\'ve done this already as a fresher.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
            ],
          ),
          TaskSection(
            heading: 'Final Job Applications — The Last Push',
            tasks: [
              RoadmapTask(
                id: 't73',
                title:
                    'Update resume with internship experience and new skills',
                desc:
                    'After your internship, your resume transforms. Add: company name, role, duration, and 3-4 bullet points of what you built or improved (with numbers if possible — "reduced API response time by 40%", "built feature used by 500+ users"). Also add any new tech you learned during the internship. This version of your resume is dramatically stronger than the pre-internship one.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't74',
                title:
                    'Apply to 20+ jobs per week on LinkedIn, Naukri, and Wellfound',
                desc:
                    'With internship experience added, your application conversion rate will be 3-5x higher. Target: Backend Developer, Fullstack Developer, Java Developer, Software Engineer roles at startups and product companies. Use Naukri for Indian companies (especially mid-size product companies). LinkedIn for both. Wellfound for funded startups. Track every application — follow up after 5 business days if no response.',
                tag: 'APPLY',
                tagClass: 't-apply',
              ),
              RoadmapTask(
                id: 't75',
                title:
                    'Prepare HR round answers — salary, goals, strengths, weaknesses',
                desc:
                    'Salary: research market rate for fresher Java developers in India (typically ₹4-8 LPA for startups, ₹6-12 LPA for product companies). Give a range, not a single number. Goals: "I want to grow as a backend engineer, contribute to scalable systems, and eventually move into system design and architecture." Weakness: pick a real one you\'ve been actively improving — never say "I work too hard."',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't76',
                title:
                    'Do 2 complete mock interviews per week — technical + HR',
                desc:
                    'At this stage, mock interviews should be full simulations: 2 DSA problems (timed, no hints), 3 Spring Boot/system design questions, and 3 HR questions — done in one 60-minute session. Record yourself if possible. Review: did you communicate your thinking clearly? Did you handle unknown questions gracefully? Did you ask clarifying questions before coding? These soft signals often decide offers.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 't77',
                title:
                    '🎯 GOAL: Land a full-time offer as a Backend / Fullstack Developer',
                desc:
                    'This is the finish line — but the journey you\'ve taken by completing every item above means you\'re genuinely ready. You\'ll have: a live, deployed project with advanced integrations; 50+ LeetCode medium problems solved; internship experience on your resume; and a clear, confident way of speaking about technical decisions. That combination puts you ahead of 95% of fresher applicants. Go get it.',
                tag: 'GOAL 🎯',
                tagClass: 't-goal',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
];
