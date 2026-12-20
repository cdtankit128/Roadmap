import '../models/roadmap_models.dart';

final List<Phase> backendRoadmapData = [
  Phase(
    id: 'b-phase-1',
    number: 'Phase I',
    headline: 'Java Core Fundamentals',
    byline: '// Week 1 · OOP · Collections · Exceptions · Lambdas & Streams',
    weeks: [
      Week(
        id: 'b-w1',
        icon: '☕',
        title: 'Week 1 — Java Core Fundamentals',
        desc: 'OOP, Collections, Generics, Interfaces, Java 8 features — the foundation everything builds on. Master this before touching Spring.',
        badge: 'Core Basics ⚡',
        defaultOpen: true,
        sections: [
          TaskSection(
            heading: 'Day 1 — Classes, Objects & Constructors',
            tasks: [
              RoadmapTask(
                id: 'b-t1',
                title: 'OOP Core — Define Classes, Objects, and Constructors',
                desc: 'Learn the blueprint concept, instance fields/methods, using \'this\', \'new\', and \'static\'. Practise creating constructor overloads.',
                tag: 'JAVA OOP',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t2',
                title: 'Practise Interview Qs: Class vs Object, Overloading, Static vs Instance',
                desc: 'Be ready to explain how objects occupy memory, static methods belong to the class, and how constructor overloading provides instantiation flexibility.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 2 — Inheritance & Polymorphism',
            tasks: [
              RoadmapTask(
                id: 'b-t3',
                title: 'Inheritance & Polymorphism — extends, super, override vs overload',
                desc: 'Implement single inheritance using \'extends\' and \'super\'. Understand compile-time (overloading) vs runtime polymorphism (method overriding with @Override).',
                tag: 'JAVA OOP',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t4',
                title: 'Practise Interview Qs: Overloading vs Overriding, Multiple Inheritance',
                desc: 'Explain how compile-time resolution differs from runtime method dispatch, and explain why Java doesn\'t support multiple class inheritance (the Diamond Problem).',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 3 — Interfaces vs Abstract Classes',
            tasks: [
              RoadmapTask(
                id: 'b-t5',
                title: 'Interfaces & Abstract Classes — When to use what',
                desc: 'Implement Interfaces (defining contract, Java 8 default/static methods) and Abstract Classes (partial implementation, sharing state/constructors).',
                tag: 'JAVA OOP',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t6',
                title: 'Practise Interview Qs: Interface vs Abstract Class, Constructors',
                desc: 'Explain the core architectural differences: interfaces define capabilities/contracts, while abstract classes provide base configurations and share instance variables.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 4 — Collections Framework',
            tasks: [
              RoadmapTask(
                id: 'b-t7',
                title: 'Collections — ArrayList, HashMap, HashSet, LinkedList, TreeMap',
                desc: 'Master when to use each collection. Practice adding/retrieving elements, using getOrDefault, and sorting custom objects.',
                tag: 'COLLECTIONS',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t8',
                title: 'Practise Interview Qs: ArrayList vs LinkedList, HashMap Internals',
                desc: 'Learn about hash collision resolution, load factor, equals/hashCode contract, and HashMap vs thread-safe ConcurrentHashMap.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 5 — Exception Handling',
            tasks: [
              RoadmapTask(
                id: 'b-t9',
                title: 'Exception Handling — Try-Catch-Finally & Checked/Unchecked',
                desc: 'Practise handling IOException/SQLException (checked) vs RuntimeException (unchecked). Write custom exceptions extending RuntimeException.',
                tag: 'EXCEPTIONS',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t10',
                title: 'Practise Interview Qs: throw vs throws, finally block execution',
                desc: 'Explain how throws propagates exceptions up the call stack and throw actually fires them. List JVM conditions where finally does not execute.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 6-7 — Java 8 Features',
            tasks: [
              RoadmapTask(
                id: 'b-t11',
                title: 'Lambdas & Stream API Pipelines',
                desc: 'Write lambda expressions for Functional Interfaces. Pipe collections through streams using filter, map, flatMap, and collect.',
                tag: 'JAVA 8',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t12',
                title: 'Optional class & Null Safety',
                desc: 'Use Optional to wrap nullable values. Master map, ifPresent, and orElseThrow patterns to eliminate NullPointerExceptions.',
                tag: 'JAVA 8',
                tagClass: 't-java',
              ),
              RoadmapTask(
                id: 'b-t13',
                title: 'Practise Interview Qs: Functional Interfaces, map() vs flatMap()',
                desc: 'Define Functional Interfaces (single abstract method) and contrast 1-to-1 map transformations with flattening nested collections.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'b-phase-2',
    number: 'Phase II',
    headline: 'HTTP, REST & Database Basics',
    byline: '// Week 2 · HTTP Protocol · REST Concept · SQL & JDBC · Multithreading',
    weeks: [
      Week(
        id: 'b-w2',
        icon: '🌐',
        title: 'Week 2 — HTTP Protocol, REST Concepts & JDBC',
        desc: 'How the internet works, what REST means, and how Java talks to databases. The core knowledge before Spring makes it all automatic.',
        badge: 'Web & DB 🌐',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Day 8 — HTTP & REST API design',
            tasks: [
              RoadmapTask(
                id: 'b-t14',
                title: 'Master HTTP Methods, Headers, and Status Codes',
                desc: 'Understand idempotent methods (GET, PUT, DELETE) and responses like 200 OK, 201 Created, 204 No Content, 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 500 Internal Server Error.',
                tag: 'HTTP',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t15',
                title: 'Learn RESTful API design principles',
                desc: 'Understand statelessness, resource-based URLs (/users/{id}), correct HTTP method usage, and JSON payload representation.',
                tag: 'REST',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t16',
                title: 'Practise Interview Qs: PUT vs PATCH, Statelessness',
                desc: 'Be prepared to explain PUT (full replacement) vs PATCH (partial update) and the scaling benefits of stateless API structures.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 9-10 — SQL & JDBC database access',
            tasks: [
              RoadmapTask(
                id: 'b-t17',
                title: 'SQL Fundamentals — CRUD & Advanced Joins',
                desc: 'Practice writing SELECT, INSERT, UPDATE, DELETE queries. Master INNER JOIN, LEFT JOIN, and RIGHT JOIN on related tables.',
                tag: 'SQL',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t18',
                title: 'SQL Aggregation & Filtering',
                desc: 'Write complex queries using GROUP BY and HAVING. Understand the database execution order (WHERE filters rows, HAVING filters groups).',
                tag: 'SQL',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t19',
                title: 'Practise Interview Qs: Joins & WHERE vs HAVING',
                desc: 'Be ready to explain how JOIN types differ in treating missing records and distinguish filtering before vs after aggregation.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 11-12 — Multithreading & Concurrency',
            tasks: [
              RoadmapTask(
                id: 'b-t20',
                title: 'Java Threads, Runnables & Sync Mechanisms',
                desc: 'Create and start threads. Practice using the synchronized keyword for critical section locking to protect shared data.',
                tag: 'CONCURRENCY',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t21',
                title: 'Atomic operations & Lock-free programming',
                desc: 'Use AtomicInteger and ConcurrentHashMap to write thread-safe classes without explicit locking overhead.',
                tag: 'CONCURRENCY',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t22',
                title: 'Practise Interview Qs: Race Conditions, Process vs Thread',
                desc: 'Explain race conditions, JVM memory layouts (heap vs stack), and how servlet containers allocate threads to individual HTTP requests.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 13-14 — Generics, Enums & Singletons',
            tasks: [
              RoadmapTask(
                id: 'b-t23',
                title: 'Java Generics and Type Safety',
                desc: 'Write generic classes and methods to enable compile-time type safety and avoid runtime ClassCastExceptions.',
                tag: 'PATTERNS',
                tagClass: 't-db',
              ),
              RoadmapTask(
                id: 'b-t24',
                title: 'Enums & Singleton Design Pattern',
                desc: 'Create type-safe enum constants. Write a thread-safe Singleton class with private constructors and getInstance(). Connect how Spring beans are singletons by default.',
                tag: 'PATTERNS',
                tagClass: 't-db',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'b-phase-3',
    number: 'Phase III',
    headline: 'Spring Boot Fundamentals',
    byline: '// Week 3 · Spring Core · Spring Boot · Spring MVC · Spring Data JPA',
    weeks: [
      Week(
        id: 'b-w3',
        icon: '🌱',
        title: 'Week 3 — Spring Framework & Spring Boot',
        desc: 'IoC, Dependency Injection, Spring Boot auto-configuration, REST controllers — this is where everything comes together.',
        badge: 'Spring Boot 🌱',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Day 15 — Spring Core & IoC',
            tasks: [
              RoadmapTask(
                id: 'b-t25',
                title: 'Understand Inversion of Control (IoC) & Spring Beans',
                desc: 'Learn how the ApplicationContext manages object lifecycles (Beans) instead of manually instantiating with \'new\'.',
                tag: 'SPRING CORE',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t26',
                title: 'Implement Dependency Injection (DI) Styles',
                desc: 'Practise Constructor Injection (recommended), Setter Injection, and Field Injection (@Autowired).',
                tag: 'SPRING CORE',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t27',
                title: 'Practise Interview Qs: Component annotations, DI preferences',
                desc: 'Explain semantic differences of @Component/@Service/@Repository/@Controller and testability benefits of constructor injection.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 16-17 — Spring Boot Architecture',
            tasks: [
              RoadmapTask(
                id: 'b-t28',
                title: 'Spring Boot Essentials — Starters & Auto-Config',
                desc: 'Understand auto-configuration, starter POMs, embedded Tomcat, and application.properties/yml configurations.',
                tag: 'SPRING BOOT',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t29',
                title: 'Setup Standard Spring Boot Project Structure',
                desc: 'Create packages for controllers, services, repositories, models, and DTOs. Place the main class with @SpringBootApplication at the root.',
                tag: 'SPRING BOOT',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t30',
                title: 'Practise Interview Qs: @SpringBootApplication breakdown',
                desc: 'Explain the composition of @SpringBootApplication: @Configuration, @EnableAutoConfiguration, and @ComponentScan.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 18-19 — Spring MVC Web Layer',
            tasks: [
              RoadmapTask(
                id: 'b-t31',
                title: 'Build REST Controllers with Spring MVC',
                desc: 'Use @RestController and request mapping annotations (@GetMapping, @PostMapping, etc.) to expose REST endpoints.',
                tag: 'SPRING MVC',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t32',
                title: 'Bind request parameters & path variables',
                desc: 'Extract query parameters with @RequestParam, URL parameters with @PathVariable, and JSON body with @RequestBody.',
                tag: 'SPRING MVC',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t33',
                title: 'Practise Interview Qs: @Controller vs @RestController',
                desc: 'Contrast HTML template rendering with direct JSON serialization using @ResponseBody.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 20-21 — Spring Data JPA',
            tasks: [
              RoadmapTask(
                id: 'b-t34',
                title: 'Entity Mapping & JPA Repositories',
                desc: 'Map database tables using @Entity, @Table, @Id, @Column. Extend JpaRepository to get CRUD operations for free.',
                tag: 'JPA',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t35',
                title: 'Custom queries & Finder methods',
                desc: 'Write query methods using Spring\'s name parser (findByEmail) and custom JPQL queries using the @Query annotation.',
                tag: 'JPA',
                tagClass: 't-spring',
              ),
              RoadmapTask(
                id: 'b-t36',
                title: 'Practise Interview Qs: JPA/Hibernate, N+1 Query Problem',
                desc: 'Explain relationship between JPA spec, Hibernate implementation, and how to fix N+1 queries using JOIN FETCH.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'b-phase-4',
    number: 'Phase IV',
    headline: 'Security, Testing & Prep',
    byline: '// Week 4 · Validation · JUnit & Mockito · JWT Auth · Interview Prep',
    weeks: [
      Week(
        id: 'b-w4',
        icon: '🎯',
        title: 'Week 4 — Security, Testing & Interview Final Prep',
        desc: 'JWT auth, exception handling, unit testing with Mockito, and the most common interview questions — everything to walk in with confidence.',
        badge: 'Interview Prep 🎯',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Day 22-23 — API validation & error handling',
            tasks: [
              RoadmapTask(
                id: 'b-t37',
                title: 'Build global exception handlers with @RestControllerAdvice',
                desc: 'Catch custom exceptions and validation errors using @ExceptionHandler to return clean JSON formats instead of raw stack traces.',
                tag: 'VALIDATION',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 'b-t38',
                title: 'Validate input payloads with Hibernate Validator',
                desc: 'Annotate DTO fields with @NotBlank, @Email, and @Min. Apply @Valid in controllers to trigger automatic validation.',
                tag: 'VALIDATION',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 'b-t39',
                title: 'Practise Interview Qs: Global Advice vs local Exception Handler',
                desc: 'Demonstrate how ControllerAdvice simplifies cross-cutting validation and standardizes API response schemas.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 24-25 — Unit Testing',
            tasks: [
              RoadmapTask(
                id: 'b-t40',
                title: 'Write Unit Tests using JUnit 5 & Mockito',
                desc: 'Test service classes in isolation. Use @Mock for repositories and @InjectMocks for services.',
                tag: 'TESTING',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 'b-t41',
                title: 'Mock behavior and verify method calls',
                desc: 'Practise setting expectations with Mockito.when().thenReturn() and verify() method calls on mocked beans.',
                tag: 'TESTING',
                tagClass: 't-prep',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 26-27 — Spring Security & JWT',
            tasks: [
              RoadmapTask(
                id: 'b-t42',
                title: 'Implement stateless authentication with JSON Web Tokens',
                desc: 'Understand JWT structure (Header.Payload.Signature) and construct verification filter chain to authenticate users.',
                tag: 'SECURITY',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 'b-t43',
                title: 'Practise Interview Qs: Auth vs Auth, JWT vs Session',
                desc: 'Explain Authentication (who) vs Authorization (what), role checking, and why JWT scaling is superior for REST.',
                tag: 'INTERVIEW',
                tagClass: 't-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 28-30 — Final interview preparation',
            tasks: [
              RoadmapTask(
                id: 'b-t44',
                title: 'Review High-Frequency Java & Spring Interview Qs',
                desc: 'Master Bean Lifecycle, @Transactional checked/unchecked gotcha, DTO pattern, Monolith vs Microservices, @Autowired duplicates, and the browser URL flow.',
                tag: 'PREP',
                tagClass: 't-prep',
              ),
              RoadmapTask(
                id: 'b-t45',
                title: 'Build end-to-end CRUD REST API project',
                desc: 'Create a complete project implementing JWT Auth, MySQL storage, JPA relations, input validation, and JUnit tests. Push to GitHub!',
                tag: 'PROJECT',
                tagClass: 't-prep',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
];
