// =====================================
// MINILANG COMPILER - JAVASCRIPT
// =====================================

let editor = null;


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
            value: '// Write your C code here\n',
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
// RUN BUTTON
// =====================================

document.getElementById('runBtn').addEventListener('click', function () {

    if (!editor) {

        output.textContent = 'Editor is not ready yet.';
        outputStatus.textContent = 'Error';

        return;
    }

    const code = editor.getValue();

    if (code.trim() === '') {

        output.textContent = 'Please write some code first.';
        outputStatus.textContent = 'Empty';

        return;
    }

    output.textContent =
        'Backend connection is not ready yet.';

    outputStatus.textContent = 'Not Connected';

});