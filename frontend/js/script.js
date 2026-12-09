
// =====================================
// MINILANG COMPILER - JAVASCRIPT
// =====================================

let editor = null;

const API_URL = 'http://localhost:5000/api/compile';


// =====================================
// OUTPUT ELEMENTS
// =====================================

const output = document.getElementById('output');
const outputStatus = document.getElementById('outputStatus');


// =====================================
// MONACO EDITOR CONFIGURATION
// =====================================

window.MonacoEnvironment = {
    getWorkerUrl: function () {

        const workerCode = `
            self.MonacoEnvironment = {
                baseUrl: 'https://cdnjs.cloudflare.com/ajax/libs/monaco-editor/0.52.2/min/'
            };

            importScripts(
                'https://cdnjs.cloudflare.com/ajax/libs/monaco-editor/0.52.2/min/vs/base/worker/workerMain.js'
            );
        `;

        return 'data:text/javascript;charset=utf-8,' +
            encodeURIComponent(workerCode);
    }
};


// =====================================
// LOAD MONACO EDITOR
// =====================================

require.config({
    paths: {
        vs: 'https://cdnjs.cloudflare.com/ajax/libs/monaco-editor/0.52.2/min/vs'
    }
});

require(['vs/editor/editor.main'], function () {

    editor = monaco.editor.create(
        document.getElementById('codeEditor'),
        {
            value: '// Write your code here\n',
            language: 'c',
            theme: 'vs-dark',
            automaticLayout: true,
            fontSize: 15,
            fontFamily: 'Consolas, monospace',

            minimap: {
                enabled: false
            },

            scrollBeyondLastLine: false,
            tabSize: 4,
            wordWrap: 'on',
            lineNumbers: 'on',
            roundedSelection: true,
            cursorBlinking: 'smooth'
        }
    );

    console.log('MiniLang Monaco Editor Loaded Successfully!');

});


// =====================================
// LANGUAGE SELECTION
// =====================================

const languageSelect = document.getElementById('language');

languageSelect.addEventListener('change', function () {

    if (!editor) return;

    const language = this.value;

    const languageMap = {
        c: 'c',
        cpp: 'cpp',
        java: 'java'
    };

    const fileMap = {
        c: 'main.c',
        cpp: 'main.cpp',
        java: 'Main.java'
    };

    monaco.editor.setModelLanguage(
        editor.getModel(),
        languageMap[language]
    );

    document.getElementById('fileName').textContent =
        fileMap[language];

});


// =====================================
// CLEAR EDITOR BUTTON
// =====================================

document.getElementById('clearBtn').addEventListener('click', function () {

    if (!editor) return;

    editor.setValue('');

    output.textContent =
        'Your program output will appear here...';

    outputStatus.textContent = 'Ready';

});


// =====================================
// CLEAR OUTPUT BUTTON
// =====================================

document.getElementById('clearOutputBtn').addEventListener('click', function () {

    output.textContent = '';

    outputStatus.textContent = 'Ready';

});


// =====================================
// RUN BUTTON - BACKEND API
// =====================================

document.getElementById('runBtn').addEventListener('click', async function () {

    const runButton = this;

    if (!editor) {

        output.textContent = 'Editor is not ready yet.';
        outputStatus.textContent = 'Error';

        return;
    }

    const code = editor.getValue();
    const language = languageSelect.value;

    if (code.trim() === '') {

        output.textContent = 'Please write some code first.';
        outputStatus.textContent = 'Empty';

        return;
    }

    if (!['java', 'c', 'cpp'].includes(language)) {

        output.textContent = 'Unsupported programming language.';
        outputStatus.textContent = 'Error';

        return;
    }

    output.textContent = 'Compiling...';
    outputStatus.textContent = 'Compiling';

    runButton.disabled = true;

    try {

        const response = await fetch(API_URL, {

            method: 'POST',

            headers: {
                'Content-Type': 'application/json'
            },

            body: JSON.stringify({
                language: language,
                code: code
            })

        });

        const result = await response.json();

        // Compilation failed
        if (!response.ok || !result.success) {

            output.textContent =
                result.error ||
                result.details ||
                'Compilation failed. Please check your code.';

            outputStatus.textContent = 'Failed';

            return;
        }

        // Show ONLY program output
        output.textContent =
            result.output && result.output.trim() !== ''
                ? result.output.trim()
                : 'Program executed successfully with no output.';

        outputStatus.textContent = 'Success';

    } catch (error) {

        output.textContent =
            'Could not connect to the backend.\n\n' +
            'Please make sure the backend server is running at http://localhost:5000';

        outputStatus.textContent = 'Connection Error';

        console.error('Backend Error:', error);

    } finally {

        runButton.disabled = false;

    }

});