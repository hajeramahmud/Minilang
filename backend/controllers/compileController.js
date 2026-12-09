
const express = require('express');
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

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

        const maxOutput = 1024 * 1024;

        const timer = setTimeout(() => {
            child.kill();
            finish(new Error('Process timed out.'));
        }, options.timeout || 10000);

        const finish = (error, result) => {
            if (settled) return;

            settled = true;
            clearTimeout(timer);

            if (error) reject(error);
            else resolve(result);
        };

        child.stdout.on('data', data => {
            stdout += data.toString();

            if (stdout.length > maxOutput) {
                child.kill();
                finish(new Error('Output limit exceeded.'));
            }
        });

        child.stderr.on('data', data => {
            stderr += data.toString();

            if (stderr.length > maxOutput) {
                child.kill();
                finish(new Error('Error output limit exceeded.'));
            }
        });

        child.on('error', error => {
            finish(error);
        });

        child.on('close', code => {
            if (code !== 0) {
                const error = new Error(
                    stderr || stdout || `Process exited with code ${code}`
                );

                error.stdout = stdout;
                error.stderr = stderr;

                finish(error);
                return;
            }

            finish(null, { stdout, stderr });
        });

        if (options.input) {
            child.stdin.end(options.input);
        } else {
            child.stdin.end();
        }
    });
};

const compileJava = async (code) => {
    const projectRoot = path.resolve(__dirname, '../..');

    const parserPath = path.join(
        projectRoot,
        'build',
        'java_parser.exe'
    );

    if (!fs.existsSync(parserPath)) {
        throw new Error('Java compiler executable not found. Build it first.');
    }

    const workspace = await fs.promises.mkdtemp(
        path.join(os.tmpdir(), 'minilang-java-')
    );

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
            throw new Error(
                'Java target code generation failed.'
            );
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

    const selectedLanguage = language.toLowerCase();

    if (selectedLanguage !== 'java') {
        return res.status(501).json({
            success: false,
            language: selectedLanguage,
            message: 'Compiler integration is not completed yet'
        });
    }

    try {
        const result = await compileJava(code);

        return res.status(200).json(result);
    } catch (error) {
        console.error('Java Compilation Error:', error.message);

        return res.status(400).json({
            success: false,
            language: 'java',
            error: error.message,
            compilerOutput: error.stdout || '',
            details: error.stderr || ''
        });
    }
};

module.exports = { compileCode };
