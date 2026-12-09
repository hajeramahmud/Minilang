
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const PROJECT_ROOT = path.resolve(__dirname, '../..');
const MAX_OUTPUT = 1024 * 1024;

const runProcess = (command, args, options = {}) => {
    return new Promise((resolve, reject) => {
        const child = spawn(command, args, {
            cwd: options.cwd,
            windowsHide: true,
            stdio: ['pipe', 'pipe', 'pipe']
        });

        let stdout = '';
        let stderr = '';
        let settled = false;

        const finish = (error, result) => {
            if (settled) return;

            settled = true;
            clearTimeout(timer);

            if (error) {
                error.stdout = stdout;
                error.stderr = stderr;
                reject(error);
            } else {
                resolve(result);
            }
        };

        const timer = setTimeout(() => {
            child.kill();
            finish(new Error('Process timed out.'));
        }, options.timeout || 10000);

        child.stdout.on('data', data => {
            stdout += data.toString();

            if (stdout.length > MAX_OUTPUT) {
                child.kill();
                finish(new Error('Output limit exceeded.'));
            }
        });

        child.stderr.on('data', data => {
            stderr += data.toString();

            if (stderr.length > MAX_OUTPUT) {
                child.kill();
                finish(new Error('Error output limit exceeded.'));
            }
        });

        child.on('error', error => {
            finish(error);
        });

        child.on('close', code => {
            if (code !== 0) {
                finish(
                    new Error(
                        stderr || stdout || `Process exited with code ${code}`
                    )
                );
                return;
            }

            finish(null, { stdout, stderr });
        });

        child.stdin.end(options.input || '');
    });
};

const createWorkspace = async (prefix) => {
    return fs.promises.mkdtemp(
        path.join(os.tmpdir(), prefix)
    );
};

// =====================================
// Java Compiler
// =====================================

const compileJava = async (code) => {
    const parserPath = path.join(
        PROJECT_ROOT,
        'build',
        'java_parser.exe'
    );

    if (!fs.existsSync(parserPath)) {
        throw new Error('Java compiler executable not found. Build it first.');
    }

    const workspace = await createWorkspace('minilang-java-');

    try {
        await fs.promises.mkdir(
            path.join(workspace, 'output')
        );

        const parserResult = await runProcess(
            parserPath,
            [],
            {
                cwd: workspace,
                input: code,
                timeout: 10000
            }
        );

        const generatedFile = path.join(
            workspace,
            'output',
            'GeneratedProgram.java'
        );

        if (!fs.existsSync(generatedFile)) {
            const error = new Error('Java target code generation failed.');
            error.stdout = parserResult.stdout;
            error.stderr = parserResult.stderr;
            throw error;
        }

        await runProcess(
            'javac',
            ['output/GeneratedProgram.java'],
            {
                cwd: workspace,
                timeout: 15000
            }
        );

        const executionResult = await runProcess(
            'java',
            ['-cp', 'output', 'GeneratedProgram'],
            {
                cwd: workspace,
                timeout: 10000
            }
        );

        return {
            success: true,
            language: 'java',
            compilerOutput: parserResult.stdout,
            output: executionResult.stdout,
            errors: executionResult.stderr
        };
    } finally {
        await fs.promises.rm(workspace, {
            recursive: true,
            force: true
        });
    }
};

// =====================================
// C Compiler
// =====================================

const compileC = async (code) => {
    const compilerPath = path.join(
        PROJECT_ROOT,
        'build',
        'c_compiler.exe'
    );

    if (!fs.existsSync(compilerPath)) {
        throw new Error('C compiler executable not found. Build it first.');
    }

    const workspace = await createWorkspace('minilang-c-');

    try {
        const parserResult = await runProcess(
            compilerPath,
            [],
            {
                cwd: workspace,
                input: code,
                timeout: 10000
            }
        );

        const generatedFile = path.join(
            workspace,
            'generated_c.c'
        );

        if (!fs.existsSync(generatedFile)) {
            const error = new Error(
                'C compilation failed. Check syntax and semantic errors.'
            );

            error.stdout = parserResult.stdout;
            error.stderr = parserResult.stderr;
            throw error;
        }

        await runProcess(
            'gcc',
            ['generated_c.c', '-o', 'generated_c.exe'],
            {
                cwd: workspace,
                timeout: 15000
            }
        );

        const executionResult = await runProcess(
            path.join(workspace, 'generated_c.exe'),
            [],
            {
                cwd: workspace,
                timeout: 10000
            }
        );

        return {
            success: true,
            language: 'c',
            compilerOutput: parserResult.stdout,
            output: executionResult.stdout,
            errors: executionResult.stderr
        };
    } finally {
        await fs.promises.rm(workspace, {
            recursive: true,
            force: true
        });
    }
};

// =====================================
// C++ Compiler
// =====================================

const compileCpp = async (code) => {
    const compilerPath = path.join(
        PROJECT_ROOT,
        'build',
        'cpp_compiler.exe'
    );

    if (!fs.existsSync(compilerPath)) {
        throw new Error('C++ compiler executable not found. Build it first.');
    }

    const workspace = await createWorkspace('minilang-cpp-');

    try {
        const sourceFile = path.join(
            workspace,
            'input.cpp'
        );

        await fs.promises.writeFile(
            sourceFile,
            code,
            'utf8'
        );

        const parserResult = await runProcess(
            compilerPath,
            [sourceFile],
            {
                cwd: workspace,
                timeout: 10000
            }
        );

        const generatedFile = path.join(
            workspace,
            'generated_cpp.cpp'
        );

        if (!fs.existsSync(generatedFile)) {
            const error = new Error(
                'C++ compilation failed. Check syntax and semantic errors.'
            );

            error.stdout = parserResult.stdout;
            error.stderr = parserResult.stderr;
            throw error;
        }

        await runProcess(
            'g++',
            [
                '-std=c++17',
                'generated_cpp.cpp',
                '-o',
                'generated_cpp.exe'
            ],
            {
                cwd: workspace,
                timeout: 15000
            }
        );

        const executionResult = await runProcess(
            path.join(workspace, 'generated_cpp.exe'),
            [],
            {
                cwd: workspace,
                timeout: 10000
            }
        );

        return {
            success: true,
            language: 'cpp',
            compilerOutput: parserResult.stdout,
            output: executionResult.stdout,
            errors: executionResult.stderr
        };
    } finally {
        await fs.promises.rm(workspace, {
            recursive: true,
            force: true
        });
    }
};

// =====================================
// Main Compile API
// =====================================

const compileCode = async (req, res) => {
    const { language, code } = req.body || {};

    const supportedLanguages = ['c', 'cpp', 'java'];

    if (
        typeof language !== 'string' ||
        !supportedLanguages.includes(language.toLowerCase())
    ) {
        return res.status(400).json({
            success: false,
            error: 'Invalid language. Supported languages: C, C++, Java'
        });
    }

    if (typeof code !== 'string' || !code.trim()) {
        return res.status(400).json({
            success: false,
            error: 'Source code is required'
        });
    }

    if (code.length > 100000) {
        return res.status(413).json({
            success: false,
            error: 'Source code is too large.'
        });
    }

    const selectedLanguage = language.toLowerCase();

    try {
        let result;

        if (selectedLanguage === 'java') {
            result = await compileJava(code);
        } else if (selectedLanguage === 'c') {
            result = await compileC(code);
        } else if (selectedLanguage === 'cpp') {
            result = await compileCpp(code);
        }

        return res.status(200).json(result);

    } catch (error) {
        console.error(
            `${selectedLanguage.toUpperCase()} Compilation Error:`,
            error.message
        );

        return res.status(400).json({
            success: false,
            language: selectedLanguage,
            error: error.message,
            compilerOutput: error.stdout || '',
            details: error.stderr || ''
        });
    }
};

module.exports = { compileCode };